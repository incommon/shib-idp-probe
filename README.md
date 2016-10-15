# Shibboleth IdP Probe

Probe a Shibboleth IdP deployment to determine software version

## Installation

Download the source, change directory to the source directory, and install the source into ``/tmp`` as follows:

```Shell
$ export BIN_DIR=/tmp/bin
$ export LIB_DIR=/tmp/lib
$ ./install.sh $BIN_DIR $LIB_DIR
```

or install into your home directory:

```Shell
$ export BIN_DIR=$HOME/bin
$ export LIB_DIR=$HOME/lib
$ ./install.sh $BIN_DIR $LIB_DIR
```

A target directory will be created if one doesn't already exist. The following files will be installed:

Executables:
* list_local_shib_idps.sh
* probe_shib_idps.sh
* summarize_global_shib_idps.sh

Library files:
* extract_IdP_entityIDs.xsl
* extract_IdP_names.xsl
* extract_InCommon_IdP_entityIDs.xsl

## Overview

Given a list of entityIDs and a metadata source, bash script ``probe_shib_idps.sh`` probes each entity and determines which of the entityIDs correspond to Shibboleth IdP deployments. For each such deployment, the script determines whether it is based on Shibboleth IdP V2 or V3 software.  See the inline help file for details:

```Shell
$ $BIN_DIR/probe_shib_idps.sh -h
```

For more documentation, including numerous examples, see the [Shibboleth IdP Probe](https://wiki.shibboleth.net/confluence/x/rIBEAQ) topic in the Shibboleth wiki.

## Compatibility

The bash scripts are compatible with both GNU/Linux and Mac OS. The XSLT scripts are written in XSLT 1.0.

## Dependencies

* [Bash Library](https://github.internet2.edu/InCommon/bash-library)
