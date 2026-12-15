# The iPhoneOS 16.5 SDK exposes armv7 stubs; deployment stays at iOS 9.0.
TARGET := iphone:clang:16.5:9.0
ARCHS = armv7
THEOS_PLATFORM_DEB_COMPRESSION_TYPE = gzip
INSTALL_TARGET_PROCESSES = iPodWhatsApp

SDKVERSION = 16.5
TARGET_PRIVATE_FRAMEWORK_PATH = $(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/Frameworks

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = iPodWhatsApp

iPodWhatsApp_FILES = main.m IPWAppDelegate.m IPWRootViewController.m
iPodWhatsApp_FRAMEWORKS = UIKit CoreGraphics AVFoundation
iPodWhatsApp_RESOURCE_DIRS = Resources
iPodWhatsApp_CFLAGS = -fobjc-arc -F$(SYSROOT)/System/Library/Frameworks
iPodWhatsApp_LDFLAGS = -F$(SYSROOT)/System/Library/Frameworks

include $(THEOS_MAKE_PATH)/application.mk

after-stage::
	@chmod 644 "$(THEOS_STAGING_DIR)/Applications/iPodWhatsApp.app/Info.plist"
	@python3 "$(THEOS_PROJECT_DIR)/scripts/validate_fullscreen.py" "$(THEOS_STAGING_DIR)/Applications/iPodWhatsApp.app"

after-package::
	@python3 "$(THEOS_PROJECT_DIR)/scripts/validate_fullscreen.py" "$(__THEOS_LAST_PACKAGE_FILENAME)"
