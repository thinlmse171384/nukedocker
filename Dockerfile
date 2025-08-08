# Sử dụng image nền Ubuntu 22.04 có sẵn CUDA Toolkit của NVIDIA
FROM nvidia/cuda:12.4.0-base-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive

# Cài đặt các gói cần thiết (bỏ qua NVIDIA repository)
RUN rm -f /etc/apt/sources.list.d/cuda*.list && \
    apt-get update && apt-get install -y --no-install-recommends \
    # Core X11/GUI libraries
    libgl1-mesa-glx \
    libgl1-mesa-dri \
    libglu1-mesa \
    libxi6 \
    libxrender1 \
    libxrandr2 \
    libxfixes3 \
    libxcursor1 \
    libxinerama1 \
    libxss1 \
    libxtst6 \
    libxdamage1 \
    libxcomposite1 \
    libfontconfig1 \
    libfreetype6 \
    # XCB libraries
    libxcb1 \
    libxcb-shape0 \
    libxcb-xfixes0 \
    libxcb-render0 \
    libxcb-shm0 \
    libxcb-glx0 \
    libxcb-dri2-0 \
    libxcb-dri3-0 \
    libxcb-present0 \
    libxcb-sync1 \
    libx11-xcb1 \
    libxcb-keysyms1 \
    libxcb-image0 \
    libxcb-icccm4 \
    libxcb-util1 \
    # Video/Audio libraries
    libxv1 \
    libasound2 \
    libasound2-dev \
    pulseaudio \
    # GTK/GNOME libraries
    libglib2.0-0 \
    libgdk-pixbuf2.0-0 \
    libgtk2.0-0 \
    libgtk-3-0 \
    libpango-1.0-0 \
    libpangocairo-1.0-0 \
    libatk1.0-0 \
    libcairo2 \
    libcairo-gobject2 \
    # System libraries
    lsb-core \
    hostname \
    iproute2 \
    curl \
    lsof \
    coreutils \
    expect \
    # Additional libraries for Nuke
    libtinfo5 \
    libxkbcommon0 \
    libxkbcommon-x11-0 \
    libdrm2 \
    libxshmfence1 \
    libxxf86vm1 \
    # OpenGL/Graphics libraries
    libgl1-mesa-dev \
    libegl1-mesa \
    libgbm1 \
    # Qt libraries (Nuke uses Qt) - thêm đầy đủ Qt5 packages
    libqt5core5a \
    libqt5gui5 \
    libqt5widgets5 \
    libqt5opengl5 \
    libqt5network5 \
    libqt5xml5 \
    libqt5dbus5 \
    libqt5x11extras5 \
    libqt5svg5 \
    qt5-qmake \
    qt5-gtk-platformtheme \
    # Additional dependencies
    libexpat1 \
    libdbus-1-3 \
    libsystemd0 \
    libuuid1 \
    libpcre3 \
    libzstd1 \
    liblzma5 \
    libbz2-1.0 \
    zlib1g \
    # SSL/Security libraries
    libssl3 \
    ca-certificates \
    # Python support (Nuke has Python integration)
    python3 \
    python3-dev \
    libpython3.10 \
    # X11 server và utilities
    xvfb \
    x11-utils \
    x11-xserver-utils \
    iptables \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Set environment variables cho Qt
ENV QT_X11_NO_MITSHM=1
ENV QT_XKB_CONFIG_ROOT=/usr/share/X11/locale

RUN apt-get update && apt-get install -y --no-install-recommends iptables x11-utils && rm -rf /var/lib/apt/lists/*

# Cài đặt thủ công libidn11
RUN cd /tmp && \
    curl -fLO http://old-releases.ubuntu.com/ubuntu/pool/main/libi/libidn/libidn11_1.33-2.2ubuntu2_amd64.deb && \
    dpkg -i libidn11_1.33-2.2ubuntu2_amd64.deb && \
    rm libidn11_1.33-2.2ubuntu2_amd64.deb

# COPY file installer Nuke (.run nhé, không phải .tgz)
COPY ./installers/Nuke*.run /usr/local/

# Cài đặt Foundry License Tools (FLT)
COPY ./Tools/FLT7.1v1/FLT*.tgz /tmp/flt-installer.tgz
RUN mkdir /tmp/flt && \
    tar -xzf /tmp/flt-installer.tgz -C /tmp/flt && \
    cd /tmp/flt/FLT* && echo "yes" | ./install.sh

# Copy file cấu hình licensing
COPY ./Tools/rlm.foundry /usr/local/foundry/LicensingTools7.1/bin/RLM/rlm.foundry
RUN chmod 755 /usr/local/foundry/LicensingTools7.1/bin/RLM/rlm.foundry

COPY ./Tools/xf_foundry.lic /usr/local/foundry/RLM/xf_foundry.lic.template

# Copy script entrypoint và install_nuke, cấp quyền chạy
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY install_nuke.sh /usr/local/bin/install_nuke.sh
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/install_nuke.sh

# Dọn dẹp
RUN rm -rf /tmp/*

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

CMD []