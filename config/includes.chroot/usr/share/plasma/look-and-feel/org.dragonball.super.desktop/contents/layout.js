// Dragon Ball Super OS - Plasma default layout.
// Clean top panel + floating bottom application dock.

var plasma = getApiVersion(1);

// Desktop wallpaper
var desktop = plasma.addContainment("org.kde.plasma.folder");
desktop.wallpaperPlugin = "org.kde.image";
desktop.currentConfigGroup = Array("Wallpaper", "org.kde.image", "General");
desktop.writeConfig("Image", "file:///usr/share/backgrounds/dragonball-super/wallpaper.png");
desktop.writeConfig("FillMode", 2);

// Top panel: launcher, virtual desktops, spacer, clock, system tray
var topPanel = new Panel("org.kde.panel");
topPanel.location = "top";
topPanel.height = gridUnit * 1.9;
topPanel.alignment = "center";
topPanel.minimumLength = 1;
topPanel.opacity = "adaptive";
topPanel.addWidget("org.kde.plasma.kickoff");
topPanel.addWidget("org.kde.plasma.pager");
topPanel.addWidget("org.kde.plasma.panelspacer");
topPanel.addWidget("org.kde.plasma.digitalclock");
topPanel.addWidget("org.kde.plasma.systemtray");

// Bottom dock: floating, centered icon tasks
var dock = new Panel("org.kde.panel");
dock.location = "bottom";
dock.height = gridUnit * 3.4;
dock.alignment = "center";
dock.minimumLength = 400;
dock.maximumLength = 900;
dock.floating = true;
dock.opacity = "translucent";
dock.hiding = "none";
dock.addWidget("org.kde.plasma.icontasks");
dock.addWidget("org.kde.plasma.showdesktop");
dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.systemmonitor.cpu");
dock.addWidget("org.kde.plasma.systemmonitor.memory");

// Icon tasks: pin the daily, creative and dev tools
var tasks = dock.widgets().filter(function (w) {
    return w.type === "org.kde.plasma.icontasks";
});
if (tasks.length > 0) {
    tasks[0].currentConfigGroup = Array("General");
    tasks[0].writeConfig("launchers", [
        "applications:firefox-esr.desktop",
        "applications:thunderbird.desktop",
        "applications:org.kde.dolphin.desktop",
        "applications:konsole.desktop",
        "applications:code.desktop",
        "applications:org.kde.krita.desktop",
        "applications:blender.desktop",
        "applications:org.kde.kdenlive.desktop",
        "applications:libreoffice-startcenter.desktop"
    ].join(","));
}
