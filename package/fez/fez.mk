################################################################################
# FEZ, built from the source of a FEZ release (or a local checkout). build.sh puts it in FEZ_SRCDIR, and Buildroot builds it with the
# project's own Makefile: plain C99 and SDL2, nothing else.
################################################################################
FEZ_VERSION = local
FEZ_SITE = $(FEZ_SRCDIR)
FEZ_SITE_METHOD = local
FEZ_DEPENDENCIES = sdl2 alsa-lib

# The Makefile's CFLAGS default is `?=` and it then appends the version with `+=`. So CFLAGS goes in through the environment (a value
# on the make command line would replace those lines, and the version define with them). -ffp-contract=off is the project's rule.
FEZ_CFLAGS = $(TARGET_CFLAGS) -std=c99 -D_DEFAULT_SOURCE -ffp-contract=off

define FEZ_BUILD_CMDS
	$(TARGET_MAKE_ENV) CFLAGS="$(FEZ_CFLAGS)" $(MAKE) -C $(@D) fez CC="$(TARGET_CC)" \
		SDL_CFLAGS="$(shell $(STAGING_DIR)/usr/bin/sdl2-config --cflags)" \
		SDL_LIBS="$(shell $(STAGING_DIR)/usr/bin/sdl2-config --libs)"
endef

# FEZ 0.10.0 moved the program from the top folder into build/; FEZ_TAG can still name an older release.
define FEZ_INSTALL_TARGET_CMDS
	f=$(@D)/build/fez; [ -f $$f ] || f=$(@D)/fez; $(INSTALL) -D -m 0755 $$f $(TARGET_DIR)/usr/bin/fez
endef

$(eval $(generic-package))
