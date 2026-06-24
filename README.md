# OS-SVS Project

## OS-SVS Directory
The key to everything is the `etc/modules.csv` file. It can be viewed and edited in OpenOffice/LibreOffice, and likely in Excel. This file describes all the attributes of all system components on its boot disk.

Everything is launched using the `make` command. 
It assembles the kernel source texts from the `src/bemsh` directory and writes the resulting modules into the `_out` directory.

Simultaneously, module listings are generated and placed in the `_out/litter` directory:
* `*.blst`  - "Raw" listing from BEMSh
* `*.lst`   - Parsed listing in CSV format
* `*.sym`   - Module identifier table in CSV format
* `*.xref`  - Module cross-references in CSV format
The latter three file types are consumed by the `dxref` program.

At the same time, modules are written to the module disk (2108). Ready-made modules for programs for which we do not have source code, as well as executable binary programs required on the boot disk, are copied there as well.

Then, the linker program (RVS - External Link Editor) is called, which creates the OS image on the boot disk (2253).

### External Prerequisites:
* The DISPAK emulator (under the executable name `dispak`) and `besmtool` must be present in your `PATH`.
* A `$HOME/.besm6` directory must exist; this is where the module disk, boot disk, and auxiliary temporary disks are created.
* The disk numbers for the module and boot disks are specified in the `etc/mdldisk` file.

### Build Commands:
* `make clean`   - Deletes the `_out` directory.
* `make clobber` - Additionally deletes the module (2108) and boot (2253) disks.

---

## dxref Directory
This directory contains a Python program that builds a global cross-reference of the kernel based on the files located in `OS-SVS/_out/litter`.

Internally, the program already constructs all of these data structures, but the GUI (User Interface) is still a work in progress.

**Usage:**
Run the command: `dxref.py <path-to-OS-SVS>`