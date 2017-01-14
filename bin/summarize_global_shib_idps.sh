#!/bin/bash

#######################################################################
# Copyright 2015--2016 Internet2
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

#######################################################################
# help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	NOTE: Run probe_shib_idps.sh before running this script!
	
	Using the results of a previously executed probe, this script 
	produces a summary list of IdP data where each list item 
	represents a single registrar. The output of this script is a 
	JSON file suitable for display on a web page. 

	Usage: ${0##*/} [-hvq] -d IO_DIR [-o OUT_DIR]
	
	The -d option is required. The IO_DIR argument is an input 
	directory that contains the output of the probe_shib_idps.sh 
	script (which happens to have an identical command-line option, 
	btw). The OUT_DIR argument to the -o option is the output 
	directory for the current script. All of the JSON files will 
	be written to this directory. If the -o option is omitted, the 
	JSON files will be written to IO_DIR instead.
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_name=${0##*/}  # equivalent to basename $0
script_bin=${0%/*}  # equivalent to dirname $0

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; quiet_mode=false; verbose_mode=false
local_opts=
while getopts ":hqvd:o:" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		q)
			quiet_mode=true
			verbose_mode=false
			#local_opts="$local_opts -$opt"
			;;
		v)
			quiet_mode=false
			verbose_mode=true
			local_opts="$local_opts -$opt"
			;;
		d)
			io_dir="$OPTARG"
			;;
		o)
			out_dir="$OPTARG"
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

if $help_mode; then
	display_help
	exit 0
fi

# check the IO directory
if [ -z "$io_dir" ]; then
	echo "ERROR: $script_name: IO_DIR (option -d) is missing" >&2
	exit 2
fi
if [ ! -d "$io_dir" ]; then
	echo "ERROR: $script_name: IO_DIR does not exist: $io_dir" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using IO_DIR: %s\n" "$io_dir"

# check the output directory
if [ -z "$out_dir" ]; then
	out_dir="$io_dir"
else
	if [ ! -d "$out_dir" ]; then
		echo "ERROR: $script_name: OUT_DIR does not exist: $out_dir" >&2
		exit 2
	fi
fi
$verbose_mode && printf "$script_name using OUT_DIR: %s\n" "$out_dir"

shift $(( OPTIND - 1 ))
if [ "$#" -ne 0 ]; then
	echo "ERROR: $script_name found $# command-line arguments (0 required)" >&2
	exit 2
fi

#######################################################################
# Initialization
#######################################################################

# Load the compatibility script
COMPATIBILITY_SCRIPT="$io_dir/compatibility.sh"
$verbose_mode && printf "$script_name sourcing compatibility script: %s\n" "$COMPATIBILITY_SCRIPT"
source "$COMPATIBILITY_SCRIPT" >&2
exit_status=$?
if [ $exit_status -ne 0 ]; then
	echo "ERROR: $script_name failed to source $COMPATIBILITY_SCRIPT (exit status $exit_status)" >&2
	exit $exit_status
fi

# sanity check
if [ ! -f "$SHIB_IDP_LOG_FILE" ]; then
	printf "ERROR: SHIB_IDP_LOG_FILE does not exist: %s\n" "$SHIB_IDP_LOG_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using file: %s\n" "$SHIB_IDP_LOG_FILE"
if [ ! -f "$NOT_SHIB_IDP_FILE" ]; then
	printf "ERROR: NOT_SHIB_IDP_FILE does not exist: %s\n" "$NOT_SHIB_IDP_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using file: %s\n" "$NOT_SHIB_IDP_FILE"
if [ ! -f "$SHIB_IDP_V3_LIST_FILE" ]; then
	printf "ERROR: SHIB_IDP_V3_LIST_FILE does not exist: %s\n" "$SHIB_IDP_V3_LIST_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using file: %s\n" "$SHIB_IDP_V3_LIST_FILE"
if [ ! -f "$SHIB_IDP_V2_LIST_FILE" ]; then
	printf "ERROR: SHIB_IDP_V2_LIST_FILE does not exist: %s\n" "$SHIB_IDP_V2_LIST_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using file: %s\n" "$SHIB_IDP_V2_LIST_FILE"
if [ ! -f "$SHIB_IDP_V_UNKNOWN_LIST_FILE" ]; then
	printf "ERROR: SHIB_IDP_V_UNKNOWN_LIST_FILE does not exist: %s\n" "$SHIB_IDP_V_UNKNOWN_LIST_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using file: %s\n" "$SHIB_IDP_V_UNKNOWN_LIST_FILE"

if $quiet_mode; then
	# redirect stdout to the bit bucket (stderr below)
	exec 1>/dev/null

	# redirect stderr to a file
	exec 2>"$ERROR_LOG_FILE"
fi

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: directory does not exist: $LIB_DIR" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using source lib directory: %s\n" "$LIB_DIR"

# library filenames (always list command_paths first)
LIB_FILENAMES="command_paths.sh
compatible_mktemp.sh
http_tools.sh
md_tools.sh"

# source lib files
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	if [ ! -f "$lib_file" ]; then
		echo "ERROR: $script_name: lib file does not exist: $lib_file" >&2
		exit 2
	fi
	$verbose_mode && printf "$script_name sourcing lib file: %s\n" "$lib_file"
	source "$lib_file"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to source lib file ($status_code) $lib_file" >&2
		exit 2
	fi
done

# create a temporary directory
#tmp_dir=$( make_temp_file -d )
#if [ ! -d "$tmp_dir" ] ; then
#	printf "ERROR: $script_name unable to create temporary dir\n" >&2
#	exit 2
#fi
#$verbose_mode && printf "$script_name creating temp dir: %s\n" "$tmp_dir"

#######################################################################
# Functions
#######################################################################

append_json_object () {
	/bin/cat <<- JSON_OBJECT
	  {
	    "registrarID": "$registrarID",
	    "numShibIdPsVersion3": $( printf "%d" "$num_shib_v3_idps" ),
	    "numShibIdPsVersion2": $( printf "%d" "$num_shib_v2_idps" ),
	    "numShibIdPsVersionUnknown": $( printf "%d" "$num_shib_v_unknown_idps" ),
	    "totalNumShibIdPs": $( printf "%d" "$total_num_shib_idps" ),
	    "numNonShibIdPs": $( printf "%d" "$num_non_shib_idps" ),
	    "totalNumIdPs": $( printf "%d" "$total_num_idps" )
	  }
JSON_OBJECT
}

print_idp_summary () {
	n=$( echo "$registrarIDs" | /usr/bin/wc -l )

	# begin output list
	printf "[\n"

	isFirstObject=true
	for registrarID in $registrarIDs; do
		# print leading comma unless this is the first object in the array
		if $isFirstObject; then
			isFirstObject=false
		else
			printf "  ,\n"
		fi
				
		# How many IdPs are Shibboleth V3 IdPs?
		num_shib_v3_idps=0
		if [ -f "$SHIB_IDP_V3_LIST_FILE" ]; then
			num_shib_v3_idps=$( /bin/cat "$SHIB_IDP_V3_LIST_FILE" \
				| $_GREP "$registrarID\$" \
				| /usr/bin/wc -l 
			)
		fi

		# How many IdPs are Shibboleth V2 IdPs?
		num_shib_v2_idps=0
		if [ -f "$SHIB_IDP_V2_LIST_FILE" ]; then
			num_shib_v2_idps=$( /bin/cat "$SHIB_IDP_V2_LIST_FILE" \
				| $_GREP "$registrarID\$" \
				| /usr/bin/wc -l 
			)
		fi

		# How many IdPs are Shibboleth IdPs of unknown version?
		num_shib_v_unknown_idps=0
		if [ -f "$SHIB_IDP_V_UNKNOWN_LIST_FILE" ]; then
			num_shib_v_unknown_idps=$( /bin/cat "$SHIB_IDP_V_UNKNOWN_LIST_FILE" \
				| $_GREP "$registrarID\$" \
				| /usr/bin/wc -l 
			)
		fi

		# How many Shibboleth IdPs in total?
		total_num_shib_idps=0
		if [ -f "$SHIB_IDP_LOG_FILE" ]; then
			total_num_shib_idps=$( /bin/cat "$SHIB_IDP_LOG_FILE" \
				| $_GREP "$registrarID\$" \
				| /usr/bin/wc -l 
			)
		fi

		# How many IdPs are not Shibboleth IdPs?
		num_non_shib_idps=0
		if [ -f "$NOT_SHIB_IDP_FILE" ]; then
			num_non_shib_idps=$( /bin/cat "$NOT_SHIB_IDP_FILE" \
				| $_GREP "$registrarID\$" \
				| /usr/bin/wc -l 
			)
		fi

		# How many total IdPs?
		total_num_idps=$(( $total_num_shib_idps + $num_non_shib_idps ))

		append_json_object
	done

	# end output list
	printf "]\n"
}

#######################################################################
# Main processing
#######################################################################

global_idp_summary_file="$out_dir/global-idp-summary.json"
/bin/rm -f "$global_idp_summary_file"

# this file has tab-separated fields
#registrarIDs=$( /bin/cat "$SHIB_IDP_NAMES_FILE" \
#	| $_CUT -f4 | $_SORT | $_UNIQ
#)
# all IdPs (Shib and non-Shib) are included in this report
registrarIDs=$( /bin/cat "$SHIB_IDP_LOG_FILE" \
	| $_CUT -f3-5 -d" " \
	| /bin/cat "$NOT_SHIB_IDP_FILE" - \
	| $_CUT -f3 -d" " | $_SORT | $_UNIQ
)
if [ -n "$registrarIDs" ]; then
	$verbose_mode && printf "$script_name printing file: %s\n" "$global_idp_summary_file"
	print_idp_summary >> "$global_idp_summary_file"
fi

exit 0
