SHELL =     /bin/bash

SCRIPTDIR =  scripts
ETCDIR =     etc
SRCDIR =     src
OUTDIR =     _out
BEMSHDIR =   $(SRCDIR)/bemsh
BINMDLDIR =  $(SRCDIR)/binmdl
BINEXEDIR =  $(SRCDIR)/binexe
LITTERDIR =  $(OUTDIR)/litter

MODULE_DB = $(ETCDIR)/modules.csv
MODULES_LST = $(OUTDIR)/modules.lst

COMP =      $(SCRIPTDIR)/basm.sh
MDLINST =   $(SCRIPTDIR)/mdlinstall.sh
LKED =      $(SCRIPTDIR)/lked.sh
LSTSPLIT =  $(SCRIPTDIR)/lstsplit.sh
CP =        cp -f
TOUCH =     touch

include $(ETCDIR)/mdldisk

TARGET_MDL_DISK ?= $(target_mdl_disk)
TARGET_BOOT_DISK ?= $(target_boot_disk)

TARGET_MDL_DIR = $(OUTDIR)/$(TARGET_MDL_DISK)
TARGET_BOOT_DIR = $(OUTDIR)/$(TARGET_BOOT_DISK)

DISPAK_DISK_DIR = $(HOME)/.besm6

-include $(MODULES_LST)

MDLSUFFIX =         .bo
MCRSUFFIX =         .mcr
BEMSHSUFFIX =       .bemsh
MCRLIBSUFFIX =      .mlib
BINMDLSUFFIX =      .bbo
EXESUFFIX =         .bex
BINEXESUFFIX =      .bbex
BEMSHLSTSUFFIX =    .blst
LSTSUFFIX =         .lst
SYMSUFFIX =         .sym
XREFSUFFIX =        .xref

ASFLAGS =

vpath %$(MCRSUFFIX)         $(BEMSHDIR)
vpath %$(BEMSHSUFFIX)       $(BEMSHDIR)
vpath %$(BEMSHLSTSUFFIX)    $(BEMSHDIR)
vpath %$(BINMDLSUFFIX)      $(BINMDLDIR)
vpath %$(BINEXESUFFIX)      $(BINEXEDIR)
vpath %$(MDLSUFFIX)         $(OUTDIR)
vpath %$(EXESUFFIX)         $(OUTDIR)
vpath %$(BLSTSUFFIX)        $(LITTERDIR)

BUILD_MODULE_LIST =     $(addprefix $(OUTDIR)/,$(addsuffix $(MDLSUFFIX),$(basename $(1))))
BUILD_MLIB_LIST =       $(addprefix $(OUTDIR)/,$(addsuffix $(MCRLIBSUFFIX),$(basename $(1))))
BUILD_EXE_LIST =        $(addprefix $(OUTDIR)/,$(addsuffix $(EXESUFFIX),$(basename $(1))))

MLIBS =                 $(call BUILD_MLIB_LIST,$(_MACROS))
MODULES_USE_MACROLIB =  $(call BUILD_MODULE_LIST,$(_MODULES_USE_MACROLIB))
MODULES_NO_MACROLIB =   $(call BUILD_MODULE_LIST,$(_MODULES_NO_MACROLIB))
MODULES_NO_SRC =        $(call BUILD_MODULE_LIST,$(_MODULES_NO_SRC))
MODULES_HAVE_SRC =      $(call BUILD_MODULE_LIST,$(_MODULES_HAVE_SRC))
MODULES =               $(MODULES_HAVE_SRC) $(MODULES_NO_SRC)

BINARY_SRC =            $(call BUILD_EXE_LIST,$(_BINARY_SRC))
BINARY_NO_SRC =         $(call BUILD_EXE_LIST,$(_BINARY_NO_SRC))
BINARY =                $(BINARY_SRC) $(BINARY_NO_SRC)
ALL_OUTPUT_TARGETS =    $(MODULES) $(BINARY)

ALL_MDL_DISK_TARGETS =  $(addprefix $(TARGET_MDL_DIR)/,$(notdir $(ALL_OUTPUT_TARGETS)))

BLST_USE_MACROLIB =          \
	$(addsuffix $(BEMSHLSTSUFFIX),$(addprefix $(LITTERDIR)/,$(notdir $(basename $(MODULES_USE_MACROLIB)))))
BLST_NO_MACROLIB =          \
	$(addsuffix $(BEMSHLSTSUFFIX),$(addprefix $(LITTERDIR)/,$(notdir $(basename $(MODULES_NO_MACROLIB)))))
ALL_BLST = $(BLST_USE_MACROLIB) $(BLST_NO_MACROLIB)
ALL_LST = $(addsuffix $(LSTSUFFIX),$(basename $(ALL_BLST)))
ALL_SYM = $(addsuffix $(SYMSUFFIX),$(basename $(ALL_BLST)))
ALL_XREF = $(addsuffix $(XREFSUFFIX),$(basename $(ALL_BLST)))
ALL_DB = $(ALL_LST) $(ALL_SYM) $(ALL_XREF)

all:    $(TARGET_BOOT_DIR)/OS-SVS $(ALL_BLST) $(ALL_DB)

test:
	@echo ALL_SYM=$(ALL_SYM)

$(TARGET_BOOT_DIR)/OS-SVS: $(TARGET_BOOT_DIR) $(ALL_MDL_DISK_TARGETS)
	$(LKED) -m $(TARGET_MDL_DISK) -b $(TARGET_BOOT_DISK)
	@$(TOUCH) $@

$(MODULES_USE_MACROLIB): ASFLAGS += -L $(OUTDIR)
$(BLST_USE_MACROLIB):    ASFLAGS += -L $(OUTDIR)
$(MODULES_USE_MACROLIB): $(MLIBS)
$(BINARY_SRC):           ASFLAGS += -L $(OUTDIR)
$(BINARY_SRC):           $(MLIBS)

$(OUTDIR):
	@mkdir -p $@

$(TARGET_MDL_DIR) $(TARGET_BOOT_DIR):
	@mkdir -p $@
	[ ! -e $(DISPAK_DISK_DIR)/$@ ] && echo -n DISK > $(DISPAK_DISK_DIR)/$(notdir $@)

$(ALL_BLST):        $(LITTERDIR)
$(ALL_DB):          $(LITTERDIR) $(LSTSPLIT)

$(LITTERDIR):   $(OUTDIR)
	@mkdir -p $@

$(MODULES_LST): $(OUTDIR) $(MODULE_DB) $(SCRIPTDIR)/genlists.sh
	@$(SCRIPTDIR)/genlists.sh > $@

$(ALL_MDL_DISK_TARGETS):    $(TARGET_MDL_DIR)

clean:
	-rm -rf $(OUTDIR)

clobber:    clean
	-rm -f $(DISPAK_DISK_DIR)/$(TARGET_MDL_DISK) $(DISPAK_DISK_DIR)/$(TARGET_BOOT_DISK)

$(OUTDIR)/%$(MCRLIBSUFFIX) : %$(MCRSUFFIX)
	$(COMP) -m -o $@ $<

$(OUTDIR)/%$(MDLSUFFIX): %$(BEMSHSUFFIX)
	$(COMP) -c -o $@ $(ASFLAGS) $<

$(LITTERDIR)/%$(BEMSHLSTSUFFIX): %$(BEMSHSUFFIX)
	$(COMP) -l $@ $(ASFLAGS) $<

$(LITTERDIR)/%$(LSTSUFFIX) $(LITTERDIR)/%$(SYMSUFFIX) $(LITTERDIR)/%$(XREFSUFFIX): $(LITTERDIR)/%$(BEMSHLSTSUFFIX)
	$(LSTSPLIT) $<

$(OUTDIR)/%$(MDLSUFFIX) : %$(BINMDLSUFFIX)
	$(CP) $< $@

$(OUTDIR)/%$(EXESUFFIX) : %$(BEMSHSUFFIX)
	$(COMP) -o $@ $(ASFLAGS) $<

$(OUTDIR)/%$(EXESUFFIX) : %$(BINEXESUFFIX)
	$(CP) $< $@

$(TARGET_MDL_DIR)/%$(MDLSUFFIX) : $(OUTDIR)/%$(MDLSUFFIX)
	$(MDLINST) $<
	@$(TOUCH) $@

$(TARGET_MDL_DIR)/%$(EXESUFFIX) : $(OUTDIR)/%$(EXESUFFIX)
	$(MDLINST) $<
	@$(TOUCH) $@
