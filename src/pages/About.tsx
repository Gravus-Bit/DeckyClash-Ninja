import { FC, useLayoutEffect, useState } from "react";
import { DialogBody, DialogControlsSection, DialogControlsSectionHeader, Field, Navigation } from "@decky/ui";
import { FiGithub } from "react-icons/fi";
import { t } from 'i18next';
import { L } from "../i18n";
import { backend, ResourceType } from "../backend";
import { DescriptionField } from "../components";

export const About: FC = () => {
  const [version, setVersion] = useState<string>();
  const [coreVersion, setCoreVersion] = useState<string>();

  useLayoutEffect(() => {
    backend.getVersion(ResourceType.PLUGIN).then((x) => {
      setVersion(x);
    });
    backend.getVersion(ResourceType.CORE).then((x) => {
      setCoreVersion(x);
    });
  }, []);
  return (
    // The outermost div is to push the content down into the visible area
    <DialogBody>
      <DialogControlsSection>
        <DescriptionField label="Decky Clash Ninja">
          Light-weight Clash/Mihomo proxy client for Steam OS, with Ninja protocol support.
        </DescriptionField>
        <Field label={t(L.INSTALLED_VERSION)} focusable>
          {version}
        </Field>
        <Field label={t(L.LICENSE)} focusable>
          BSD 3-Clause
        </Field>
        <Field
          label={t(L.GITHUB_REPO)}
          onClick={() => {
            Navigation.NavigateToExternalWeb(
              "https://github.com/Gravus-Bit/DeckyClash-Ninja"
            );
          }}
        >
          <div style={{ display: "flex", alignItems: "center", gap: "8px" }} >
            <FiGithub style={{ display: "block" }} />
            Gravus-Bit/DeckyClash-Ninja
          </div>
        </Field>

      </DialogControlsSection>
      <DialogControlsSection>
        <DialogControlsSectionHeader>
          {t(L.DEPENDENCY)}
        </DialogControlsSectionHeader>
        <DescriptionField label="Mihomo Ninja">
          Mihomo kernel with added Ninja protocol support.
          <br />
          <i>Decky Clash Ninja is powered by Mihomo Ninja.</i>
        </DescriptionField>
        <Field label={t(L.INSTALLED_VERSION)} focusable>
          {coreVersion}
        </Field>
        <Field label={t(L.LICENSE)} focusable>
          GPL 3.0
        </Field>
        <Field
          label={t(L.GITHUB_REPO)}
          onClick={() => {
            Navigation.NavigateToExternalWeb(
              "https://github.com/kachetong1314/mihomo-ninja"
            );
          }}
        >
          <div style={{ display: "flex", alignItems: "center", gap: "8px" }} >
            <FiGithub style={{ display: "block" }} />
            kachetong1314/mihomo-ninja
          </div>
        </Field>
      </DialogControlsSection>
    </DialogBody>
  );
};
