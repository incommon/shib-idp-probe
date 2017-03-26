#!/bin/bash

#######################################################################
# Copyright 2017 Internet2
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#######################################################################

# Usage: list_IdP_entityIDs.sh [-f MD_PATH] [REGISTRAR_ID]
#
# The optional REGISTRAR_ID command-line argument is a known value 
# of the mdrpi:RegistrationInfo/@registrationAuthority XML attribute 
# in SAML metadata. If the REGISTRAR_ID argument is omitted on the 
# command line, the script outputs a list of all IdP entityIDs. 
# Otherwise the script outputs the entityIDs of IdPs registered by 
# the given registrar.
#
# The argument of the -f option is the path to a local SAML metadata 
# file. If the -f option is omitted, the script relies on metadata query
# server (i.e., a server that conforms to the Metadata Query Protocol).
#
# Note: The -f option is NOT YET IMPLEMENTED and so the -f option is 
# a REQUIRED option at this time.

#######################################################################
# Bootstrap
#######################################################################

script_name=${0##*/}  # equivalent to basename $0

# determine the lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: LIB_DIR does not exist: $LIB_DIR" >&2
	exit 2
fi

# path to XSL stylesheet
xsl_path="$LIB_DIR/entityIDs_IdP_list_txt.xsl"
if [ ! -f "$xsl_path" ]; then
	echo "ERROR: $script_name: XSL stylesheet does not exist: $xsl_path" >&2
	exit 2
fi

#######################################################################
# Process command-line options and arguments
#######################################################################

md_file_mode=false
while getopts ":f:" opt; do
	case $opt in
		f)
			md_file_mode=true
			md_path="$OPTARG"
			;;
		\?)
			echo "ERROR: $script_name: Unrecognized option: -$OPTARG" >&2
			exit 2
			;;
		:)
			echo "ERROR: $script_name: Option -$OPTARG requires an argument" >&2
			exit 2
			;;
	esac
done

# check the metadata file
if $md_file_mode; then
	if [ -z "$md_path" ]; then
		echo "ERROR: $script_name: option -f requires an argument" >&2
		exit 2
	fi
	if [ ! -f "$md_path" ]; then
		echo "ERROR: $script_name: file does not exist: $md_path" >&2
		exit 2
	fi
else
	echo "ERROR: $script_name: option -f is a REQUIRED option" >&2
	exit 2
fi

# parse the metadata file
shift $(( OPTIND - 1 ))
if [ $# -eq 0 ]; then
	# list all IdP entityIDs
	/usr/bin/xsltproc $xsl_path $md_path
elif [ $# -eq 1 ]; then
	# list entityIDs of IdPs registered by the given registrar
	/usr/bin/xsltproc --stringparam registrationAuthority $1 $xsl_path $md_path
else
	echo "ERROR: $script_name: wrong number of arguments: $# (0 or 1 required)" >&2
	exit 2
fi
