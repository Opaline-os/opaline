# opaline: a bootable Fedora image with the frosted glass desktop on top.
#
#   podman build -t opaline .
#   podman build --build-arg AUTOLOGIN_USER=tester -t opaline:test .   (test builds only)
#
# build/image.sh wraps this and turns the result into a VM disk or installer ISO.

# --- fonts --------------------------------------------------------------------
# Plus Jakarta Sans, pinned to one google/fonts commit and checked, so the
# build can't silently pick up a different file. A stage of its own because
# the art below draws with it too (the name on the boot screen).
FROM --platform=$BUILDPLATFORM registry.fedoraproject.org/fedora:45 AS fonts
RUN set -eu; \
    base=https://raw.githubusercontent.com/google/fonts/8b11abe44fd77de37dc0b451d782c2b21335d684/ofl/plusjakartasans; \
    mkdir -p /fonts; cd /fonts; \
    curl -fsSLo PlusJakartaSans-VF.ttf "$base/PlusJakartaSans%5Bwght%5D.ttf"; \
    curl -fsSLo PlusJakartaSans-Italic-VF.ttf "$base/PlusJakartaSans-Italic%5Bwght%5D.ttf"; \
    curl -fsSLo OFL.txt "$base/OFL.txt"; \
    printf '%s\n' \
      "89b3fb38aa0d275d7a731d0d817a4f1622b316b4d7fbdedcf02ee9099ff68bc8  PlusJakartaSans-VF.ttf" \
      "9529eb888668b6a3c6dd75b6341a2fc5263fb6c9e788822e6117c29dd9e8b115  PlusJakartaSans-Italic-VF.ttf" \
      "995c7199cab65954f545996326755daee7b63cc6b42b06c13da1f9502ab08a99  OFL.txt" | sha256sum -c --quiet

# --- the small AI behind the Explain button -----------------------------------
# Qwen2.5 1.5B Instruct (Apache-2.0), quantized to about 1 GB, pinned to one
# commit and checked like the fonts. It runs on the computer itself, so
# explaining a problem needs no account and sends nothing anywhere. A stage of
# its own so the download happens once and stays cached.
FROM --platform=$BUILDPLATFORM registry.fedoraproject.org/fedora:45 AS model
RUN set -eu; \
    base=https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/91cad51170dc346986eccefdc2dd33a9da36ead9; \
    mkdir -p /model; cd /model; \
    curl -fsSLo qwen2.5-1.5b-instruct-q4_k_m.gguf "$base/qwen2.5-1.5b-instruct-q4_k_m.gguf"; \
    curl -fsSLo LICENSE "$base/LICENSE"; \
    printf '%s\n' \
      "6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e  qwen2.5-1.5b-instruct-q4_k_m.gguf" \
      "832dd9e00a68dd83b3c3fb9f5588dad7dcf337a0db50f7d9483f310cd292e92e  LICENSE" | sha256sum -c --quiet

# --- art: everything visual is drawn from code at build time -----------------
# These are plain image files, so on a cross-build this stage runs natively.
FROM --platform=$BUILDPLATFORM registry.fedoraproject.org/fedora:45 AS art
RUN dnf -y -q install python3-pillow python3-numpy librsvg2-tools xcursorgen && dnf clean all
COPY art/ /art/
COPY shell/assets/mark.svg /art/mark.svg
COPY --from=fonts /fonts/ /fonts/
RUN mkdir -p /out/backgrounds /out/cursors/Opaline-Delta /out/sounds /out/plymouth /out/panes /out/avatars /out/fastfetch \
 && python3 /art/wallpaper.py /out/backgrounds/swell.png 3840 2160 \
 && python3 /art/wallpaper.py /out/backgrounds/coral.png 3840 2160 coral \
 && python3 /art/wallpaper.py /out/backgrounds/mint.png 3840 2160 mint \
 && python3 /art/wallpaper.py /out/backgrounds/graphite.png 3840 2160 graphite \
 && for p in swell coral mint graphite; do python3 /art/wallpaper.py /out/backgrounds/$p-dark.png 3840 2160 $p-dark; done \
 && python3 /art/cursors.py /out/cursors/Opaline-Delta \
 && python3 /art/sounds.py /out/sounds \
 && python3 /art/bootsplash.py /art/mark.svg /fonts/PlusJakartaSans-VF.ttf /out/plymouth /out/panes \
 && python3 /art/avatars.py /out/avatars \
 && python3 /art/fastfetch_logo.py /art/mark.svg /out/fastfetch/logo.txt 30

# --- hyprland -----------------------------------------------------------------
# The same Hyprland the COPR ships, rebuilt with Opaline's patches
# (patches/hyprland/; for now, just letting apps minimize). Pinned to the
# build the patches were written against: when the COPR moves on, bump
# HYPRLAND_NEVR and the Release below together, and the build fails loudly if a
# patch no longer applies.
FROM registry.fedoraproject.org/fedora:45 AS hyprland
ARG HYPRLAND_NEVR=hyprland-0.57.2-4.fc45
COPY system/etc/yum.repos.d/hyprland-sdegler.repo /etc/yum.repos.d/
COPY patches/hyprland/ /patches/
# bsdtar unpacks the source: the x86_64 build runs under Rosetta, where GNU
# tar 1.35 gets "Function not implemented" on every file it extracts. It has to
# be a macro file: rpmuncompress reads those and ignores rpmbuild --define.
RUN dnf -y install --setopt=install_weak_deps=False rpm-build dnf-plugins-core patch bsdtar \
 && echo '%__tar /usr/bin/bsdtar' > /etc/rpm/macros.bsdtar \
 && dnf -y download --source "$HYPRLAND_NEVR" \
 && rpm -i hyprland-*.src.rpm \
 && cd /root/rpmbuild/SPECS \
 && sed -i -e 's/^Release:.*/Release:        4.opaline1%{?dist}/' \
           -e '/^%autosetup/a for p in /patches/*.patch; do patch -p1 --fuzz=0 -i "$p" || exit 1; done' hyprland.spec \
 && dnf -y builddep hyprland.spec \
 && rpmbuild -bb --nocheck hyprland.spec \
 && mkdir /rpms && cp /root/rpmbuild/RPMS/*/hyprland-[0-9]*.rpm /rpms/ \
 && ls /rpms

# --- the OS -------------------------------------------------------------------
FROM quay.io/fedora/fedora-bootc:45

ARG AUTOLOGIN_USER=""
ARG TARGETARCH

COPY system/etc/yum.repos.d/hyprland-sdegler.repo /etc/yum.repos.d/

RUN dnf -y install --setopt=install_weak_deps=False \
        hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk hyprpolkitagent hypridle grimblast \
        quickshell qt6-qtsvg qt6-qtimageformats \
        greetd \
        pipewire wireplumber pipewire-pulseaudio pipewire-utils \
        NetworkManager-wifi bluez upower brightnessctl playerctl \
        mesa-dri-drivers mesa-vulkan-drivers \
        nautilus gnome-calculator loupe geary ptyxis firefox \
        gnome-software gnome-software-rpm-ostree flatpak \
        adw-gtk3-theme adwaita-icon-theme adwaita-sans-fonts adwaita-mono-fonts google-noto-color-emoji-fonts \
        gnome-keyring libnotify xdg-user-dirs wl-clipboard jq egl-utils dbus-tools dconf glib2 desktop-file-utils gtk-update-icon-cache fontconfig \
        iwlwifi-mvm-firmware iwlwifi-dvm-firmware alsa-sof-firmware tuned-ppd \
        plymouth plymouth-scripts plymouth-plugin-script plymouth-plugin-label \
 && if [ "$TARGETARCH" = amd64 ]; then \
        : "Intel-only niceties: thermal management and hardware video decoding"; \
        dnf -y install --setopt=install_weak_deps=False --skip-unavailable thermald intel-media-driver libva-intel-media-driver; \
    fi \
 && dnf clean all

# Hyprland with Opaline's patches, over the stock one from the layer above.
# --oldpackage because the COPR may have moved past the pinned version, and
# --nosignature because it was built a stage ago, not downloaded.
COPY --from=hyprland /rpms/ /tmp/hyprland-rpms/
RUN rpm -U --oldpackage --replacepkgs --nosignature /tmp/hyprland-rpms/*.rpm \
 && rm -rf /tmp/hyprland-rpms

# VMs have no radios, so vm-wifi and vm-bluetooth give them pretend ones: a
# Wi-Fi access point inside the VM that carries its real network (so Opaline
# sees Wi-Fi, not a cable) and a virtual Bluetooth adapter. Both services skip
# real hardware. bluez-libs-devel is only here for btvirt, which Fedora ships in it.
RUN dnf -y install --setopt=install_weak_deps=False hostapd dnsmasq dhcpcd bluez-libs-devel \
        "kernel-modules-internal-$(rpm -q --qf '%{VERSION}-%{RELEASE}' kernel-core)" \
 && dnf clean all

# Everyday conveniences, in their own layer so the big one above stays cached:
# clipboard history, typing emoji, Night Light, printers that just show up,
# USB sticks and phones formatted somewhere else, and the dialog Hyprland
# shows when an app stops responding (it nags on startup without it), and
# llama.cpp, which runs the small AI behind the Explain button on problem notices,
# and what the Music app's engine plays through: GStreamer with the common
# codecs (FLAC, Ogg, Opus, MP3, WAV), straight into PipeWire.
RUN dnf -y install --setopt=install_weak_deps=False \
        cliphist wtype hyprsunset unicode-emoji hyprland-guiutils fastfetch python3-llama-cpp-python \
        python3-gobject python3-dbus gstreamer1 gstreamer1-plugins-base gstreamer1-plugins-good pipewire-gstreamer gdk-pixbuf2 \
        cups cups-filters ipp-usb avahi nss-mdns \
        gvfs-mtp exfatprogs ntfs-3g \
 && dnf clean all

COPY --from=fonts /fonts/ /usr/share/fonts/plus-jakarta-sans/
COPY --from=model /model/ /usr/share/opaline/models/
RUN fc-cache -f /usr/share/fonts/plus-jakarta-sans

# Flathub, so the store has more than what Fedora packages
RUN mkdir -p /etc/flatpak/remotes.d \
 && curl -fsSLo /etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo

COPY system/ /
COPY shell/ /usr/share/opaline/shell/
COPY --from=art /out/backgrounds/ /usr/share/backgrounds/opaline/
# the cursors are their own theme: Hyprland lets a theme's Inherits= override
# its own cursors, and the app icons need to inherit Adwaita
COPY --from=art /out/cursors/ /usr/share/icons/
COPY --from=art /out/sounds/ /usr/share/sounds/
COPY --from=art /out/plymouth/ /usr/share/plymouth/themes/opaline/
COPY --from=art /out/panes/ /usr/share/opaline/shell/assets/
COPY --from=art /out/avatars/ /usr/share/opaline/avatars/
COPY --from=art /out/fastfetch/ /usr/share/opaline/fastfetch/

RUN set -eu; \
    sed -i -e 's/^NAME=.*/NAME="Opaline"/' \
           -e 's/^PRETTY_NAME=.*/PRETTY_NAME="Opaline (Fedora 45)"/' \
           -e '/^VARIANT=/d' -e '/^VARIANT_ID=/d' -e '/^LOGO=/d' /usr/lib/os-release; \
    printf 'VARIANT="Opaline"\nVARIANT_ID=opaline\nLOGO=opaline-logo\n' >> /usr/lib/os-release; \
    dconf update; \
    gtk-update-icon-cache -qf /usr/share/icons/Opaline; \
    update-desktop-database -q /usr/share/applications; \
    glib-compile-schemas /usr/share/glib-2.0/schemas; \
    if [ -n "$AUTOLOGIN_USER" ]; then \
        printf '\n# test build: log straight in\n[initial_session]\ncommand = "systemd-cat --identifier=opaline-session opaline-session"\nuser = "%s"\n' "$AUTOLOGIN_USER" >> /etc/greetd/config.toml; \
    else \
        cat /usr/share/opaline/greetd/setup-session.toml >> /etc/greetd/config.toml; \
    fi; \
    systemd-sysusers /usr/lib/sysusers.d/opaline-setup.conf; \
    systemctl enable greetd.service bluetooth.service NetworkManager.service tuned.service tuned-ppd.service cups.socket avahi-daemon.service \
        opaline-update.timer opaline-update-status.service opaline-hide-boot-menu.service opaline-ai.service \
        opaline-vm-wifi.service opaline-vm-bluetooth.service; \
    : "bootc's own update timer restarts the computer by itself; ours only downloads"; \
    systemctl mask bootc-fetch-apply-updates.timer; \
    : "the shell is the password prompt now; two agents would fight over it"; \
    systemctl --global mask hyprpolkitagent.service; \
    if [ -e /usr/lib/systemd/system/thermald.service ]; then systemctl enable thermald.service; fi; \
    systemctl set-default graphical.target; \
    : "drop dnf leftovers that do not belong in a bootable image"; \
    rm -rf /run/dnf /run/selinux-policy /var/log/dnf5.log* /var/cache/libdnf5 /var/lib/dnf /tmp/*

# The boot screen has to be inside the initramfs, so rebuild it with the theme in.
RUN set -eu; \
    plymouth-set-default-theme opaline; \
    kver="$(cd /usr/lib/modules && echo *)"; \
    : "/root points at var/roothome, which only exists once booted; dracut chokes on the dangling link"; \
    mkdir -p /var/roothome; \
    dracut --force "/usr/lib/modules/$kver/initramfs.img" "$kver"; \
    : "rm, not rmdir: building x86_64 through Rosetta leaves its cache in root's home"; \
    rm -rf /var/roothome; \
    rm -rf /var/tmp/* /tmp/*

# The version is the Monday it ships (2026.12.07; see "Update Monday" in the
# README). Last, so a new version only redoes this tiny layer. bootc and
# Settings > Updates read the label; fastfetch and friends read os-release.
ARG OPALINE_VERSION=dev
# Where installs get Opaline from and look for updates (ghcr.io/you/opaline:latest).
# build/release.sh sets it; local builds leave it out and stay put.
ARG OPALINE_IMAGE=""
LABEL org.opencontainers.image.version="$OPALINE_VERSION"
RUN sed -i '/^IMAGE_ID=/d; /^IMAGE_VERSION=/d' /usr/lib/os-release; \
    printf 'IMAGE_ID=opaline\nIMAGE_VERSION="%s"\n' "$OPALINE_VERSION" >> /usr/lib/os-release; \
    if [ -n "$OPALINE_IMAGE" ]; then mkdir -p /usr/lib/opaline && printf '%s\n' "$OPALINE_IMAGE" > /usr/lib/opaline/update-image; \
    else rm -f /usr/lib/opaline/update-image; fi

# Checks this is a proper bootc image. Rosetta doesn't implement a system call
# the check needs, so x86_64 builds through it pass LINT=0; the ARM build
# checks the same Containerfile.
ARG LINT=1
RUN if [ "$LINT" = 1 ]; then bootc container lint; fi
