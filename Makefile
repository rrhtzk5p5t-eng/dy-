TARGET := iphone:clang:latest:15.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = Aweme

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DYSanShengNie

DYSanShengNie_FILES = Tweak.m DYSSNBar.m DYSSNIcons.m DYSSNSettings.m DYSSNSettingsViewController.m DYSSNConsentViewController.m
DYSanShengNie_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
DYSanShengNie_FRAMEWORKS = UIKit Foundation QuartzCore PhotosUI
# 全能签注入、无越狱：不链接 CydiaSubstrate，纯 runtime swizzling
DYSanShengNie_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/tweak.mk
