import asyncio
import base64
import email
import email.message
import hashlib
import shutil
import tempfile
from typing import Dict, Optional, Tuple
import os
import urllib.request
import urllib.parse
import http.client

import core
import decky
from decky import logger
import utils
import metadata

SUBSCRIPTIONS_DIR = os.path.join(decky.DECKY_PLUGIN_SETTINGS_DIR, "subscriptions")

SubscriptionDict = Dict[str, str]
Subscription = Tuple[str, str]

_NINJA_PASS_HEADERS = {
    "subscription-pass-info": ("ninja-pass-info", "#!PASS-INFO "),
    "ninja-pass-info": ("ninja-pass-info", "#!PASS-INFO "),
    "subscription-pass2-info": ("ninja-pass2-info", "#!PASS2-INFO "),
    "ninja-pass2-info": ("ninja-pass2-info", "#!PASS2-INFO "),
    "subscription-pass3-info": ("ninja-pass3-info", "#!PASS3-INFO "),
    "ninja-pass3-info": ("ninja-pass3-info", "#!PASS3-INFO "),
}

def get_path(filename: str) -> str:
    return os.path.join(SUBSCRIPTIONS_DIR, filename + ".yaml")

def _user_agent(user_agent_override: Optional[str] = None) -> str:
    if user_agent_override is not None and user_agent_override.strip() != "":
        return user_agent_override.strip()
    return "clash-ninja/2.5.3 pass 1.0 " \
           f"mihomo/{core.LAST_CORE_VERSION} " \
           f"clash.meta/{core.LAST_CORE_VERSION} " \
            "clash-verge/2.5.0 mihomo.party/v1.9.5 FlClash/v0.8.93 " \
           f"{metadata.PACKAGE_NAME}/{decky.DECKY_PLUGIN_VERSION}"

def _decode_ninja_pass_header(value: str, key: str) -> Optional[str]:
    """Decode a PASS-INFO response header supplied by a Ninja subscription."""
    try:
        encoded = value.strip()
        encoded += "=" * (-len(encoded) % 4)
        cipher = base64.b64decode(encoded, validate=True)
        decoded = cipher.decode("utf-8").strip()
        if not (decoded.startswith("{") and decoded.endswith("}")):
            return None
        digest = hashlib.sha256(key.encode("utf-8")).digest()
        plain = bytes(b ^ digest[i % len(digest)] for i, b in enumerate(cipher))
        return base64.b64encode(plain).decode("ascii")
    except Exception as e:
        logger.debug(f"_decode_ninja_pass_header: {key} failed: {e}")
        return None

def _apply_ninja_pass_info(data: bytes, headers: email.message.Message) -> bytes:
    """Prepend PASS-INFO credentials from Ninja response headers when missing."""
    pass_lines = []
    for header_name, value in headers.items():
        header = _NINJA_PASS_HEADERS.get(header_name.lower())
        if header is None:
            continue
        key, marker = header
        plain = _decode_ninja_pass_header(value, key)
        if plain is None:
            logger.debug(f"_apply_ninja_pass_info: ignoring invalid {header_name} header")
            continue
        pass_lines.append(marker + plain)
    if not pass_lines:
        return data
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError as e:
        logger.debug(f"_apply_ninja_pass_info: subscription is not UTF-8: {e}")
        return data

    existing_lines = text.split("\n")
    missing_lines = []
    for pass_line in pass_lines:
        payload = pass_line.partition("-INFO ")[2]
        if not any(payload in line for line in existing_lines):
            missing_lines.append(pass_line)
    if not missing_lines:
        return data
    logger.debug(f"_apply_ninja_pass_info: adding {len(missing_lines)} PASS-INFO line(s)")
    return ("\n".join(missing_lines) + "\n" + text).encode("utf-8")

def _deduplicate_name(now_subs: SubscriptionDict, filename: str) -> Optional[str]:
    def check_exist(name) -> bool:
        is_exist = False
        for sub_name in now_subs:
            if sub_name == name:
                is_exist = True
                break
        return is_exist
    if check_exist(filename):
        available = False
        for i in range(100):
            if not check_exist(f'{filename}_{i}'):
                filename = f'{filename}_{i}'
                available = True
                break
        if not available:
            return None
    return filename

def download_sub(
    url: str,
    now_subs: SubscriptionDict,
    timeout: Optional[float] = None,
    user_agent: Optional[str] = None,
) -> Tuple[bool, Subscription | str]:
    """
    Download new subscription
    Args:
        url: Subscription url
        now_subs: Currently subscriptions list
        timeout: Download timeout
        user_agent: Override subscription request User-Agent
    Returns:
        tuple(bool, Subscription | str)
        bool: Whether download success
        Subscription | str: Subscription detail or error message
    """
    logger.info(f"downloading subscription: {utils.redact_url(url)}")
    if not os.path.exists(SUBSCRIPTIONS_DIR):
        os.mkdir(SUBSCRIPTIONS_DIR)
    try:
        ua = _user_agent(user_agent)
        req = urllib.request.Request(url, headers={"User-Agent": ua})
        logger.debug(f"download_sub: request headers: {req.header_items()}")
        resp: http.client.HTTPResponse = urllib.request.urlopen(
            req, timeout=timeout, context=utils.get_ssl_context())
    except Exception as e:
        logger.error(f"download_sub: failed with {e}")
        return False, f"Exception: {e}"

    logger.debug(f"download_sub: status code: {resp.status}")
    if isinstance(resp.status, int) and resp.status != 200:
        logger.debug(f"download_sub: response body: {resp.read()}")
        return False, f"Invalid status code: {resp.status}"

    # get file name
    msg = email.message.Message()
    msg.add_header('content-disposition', resp.headers.get('content-disposition')) # type: ignore
    msg.add_header('content-type', resp.headers.get('content-type')) # type: ignore
    filename = msg.get_filename()

    if filename is None or filename == '':
        url_parts = urllib.parse.urlparse(url)
        paths = url_parts.path.split('/')
        if len(paths) > 0:
            filename = paths[-1]
    if filename is None or filename == '':
        filename = utils.rand_thing()
    if filename.lower().endswith('.yml'):
        filename = filename[:-4]
    if filename.lower().endswith('.yaml'):
        filename = filename[:-5]

    filename = _deduplicate_name(now_subs, filename)
    if filename is None:
        logger.error(f'download_sub: failed to deduplicate name: {filename}')
        return False, 'No available filename'

    filename = utils.sanitize_filename(filename)
    path = get_path(filename)
    logger.info(f'saving to {path}')

    try:
        if os.path.exists(path):
            logger.warning(f'download_sub: file exists, removing ...')
            os.remove(path)
        with open(path, 'xb') as out_file:
            out_file.write(_apply_ninja_pass_info(resp.read(), resp.headers))
    except Exception as e:
        logger.error(f"download_sub: io error: {e}")
        return False, f"IO error: {e}"
    
    valid = core.CoreController.check_config(path)
    if not valid:
        logger.error("download_sub: invalid config")
        try:
            os.remove(get_path(filename))
        except Exception as e:
            logger.error(f"download_sub: error removing file: {e}")
        return False, "Invalid config"
    
    return True, (filename, url)

def import_sub(file_name: str, data: bytes, now_subs: SubscriptionDict) -> Tuple[bool, Subscription | str]:
    """
    Import subscription from file data
    Args:
        file_name: Original file name
        data: File content
        now_subs: Currently subscriptions list
    Returns:
        tuple(bool, Subscription | str)
        bool: Whether import success
        Subscription | str: Subscription detail or error message
    """
    if not os.path.exists(SUBSCRIPTIONS_DIR):
        os.mkdir(SUBSCRIPTIONS_DIR)

    filename = file_name or utils.rand_thing()
    if filename.lower().endswith('.yml'):
        filename = filename[:-4]
    if filename.lower().endswith('.yaml'):
        filename = filename[:-5]

    filename = _deduplicate_name(now_subs, filename)
    if filename is None:
        logger.error(f'import_sub: failed to deduplicate name: {filename}')
        return False, 'No available filename'

    filename = utils.sanitize_filename(filename)
    path = get_path(filename)
    logger.info(f'import_sub: saving to {path}')

    try:
        if os.path.exists(path):
            logger.warning(f'import_sub: file exists, removing ...')
            os.remove(path)
        with open(path, 'xb') as out_file:
            out_file.write(data)
    except Exception as e:
        logger.error(f"import_sub: io error: {e}")
        return False, f"IO error: {e}"

    valid = core.CoreController.check_config(path)
    if not valid:
        logger.error("import_sub: invalid config")
        try:
            os.remove(get_path(filename))
        except Exception as e:
            logger.error(f"import_sub: error removing file: {e}")
        return False, "Invalid config"

    return True, (filename, f"local://{filename}")

async def update_sub(name: str, url: str, timeout: float, user_agent: Optional[str] = None) -> Optional[str]:
    target_path = get_path(name)
    temp_path: Optional[str] = None
    try:
        with tempfile.NamedTemporaryFile(
            "wb",
            prefix=f".{utils.sanitize_filename(name)}.",
            suffix=".tmp",
            dir=SUBSCRIPTIONS_DIR,
            delete=False,
        ) as temp_file:
            temp_path = temp_file.name

        ua = _user_agent(user_agent)
        req = urllib.request.Request(url, headers={'User-Agent': ua})
        logger.debug(f"update_sub: request headers: {req.header_items()}")

        await utils.get_url_to_file(req, temp_path, timeout, transform=_apply_ninja_pass_info)

        valid = core.CoreController.check_config(temp_path)
        if not valid:
            logger.error(f"update_sub: invalid config for {name}")
            raise ValueError("Invalid config")

        if os.path.exists(target_path):
            os.remove(target_path)
        os.replace(temp_path, target_path)
        temp_path = None
    except Exception as e:
        logger.error(f"update_sub: update {name} with error {e}")
        return str(e)
    finally:
        if temp_path is not None:
            try:
                os.remove(temp_path)
            except FileNotFoundError:
                pass
            except Exception as e:
                logger.error(f"update_sub: error removing temp file {temp_path}: {e}")
    return None

def duplicate_sub(subs: SubscriptionDict, name: str) -> Optional[str]:
    if name not in subs:
        return None
    new_name = _deduplicate_name(subs, name)
    if new_name is None:
        logger.error("duplicate_sub: failed to deduplicate name")
        return None
    try:
        shutil.copyfile(get_path(name), get_path(new_name))
    except Exception as e:
        logger.error(f"duplicate_sub: error {e}")
        return None
    return new_name
