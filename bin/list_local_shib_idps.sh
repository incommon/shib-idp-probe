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
	
	Given the results of a previously executed probe, this script
	converts the flat text files produced by that probe into a set 
	of JSON files suitable for display on a web page. 
	Each run of this script also produces two IdP summary files in 
	JSON file format.

	Usage: ${0##*/} [-hvq] [-23] -d IO_DIR [-o OUT_DIR] REGISTRAR_ID
	
	The -d option is required. The IO_DIR argument is an input 
	directory that contains the output of the probe_shib_idps.sh 
	script (which happens to have an identical command-line option, 
	btw). The OUT_DIR argument to the -o option is the output 
	directory for the current script. All of the JSON files will 
	be written to this directory. If the -o option is omitted, the 
	JSON files will be written to IO_DIR instead.
	
	By default, the script produces three disjoint lists of Shibboleth 
	IdPs, in three separate files. One file lists all instances of 
	Shibboleth IdP V3, a second file lists all V2 instances, and a 
	third file lists all Shibboleth IdP instances of unknown version. 
	If the -3 option is given, only the list of Shibboleth IdP V3 
	instances is output. Similarly, if the -2 option is given, only
	the list of V2 instances is output.	
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_name=${0##*/}  # equivalent to basename $0
script_bin=${0%/*}  # equivalent to dirname $0

# library filenames
COMMAND_PATHS_FILENAME=command_paths.sh
COMPATIBLE_MKTEMP_FILENAME=compatible_mktemp.sh
MD_TOOLS_FILENAME=md_tools.sh

#######################################################################
# Process command-line options and arguments
#######################################################################

print_v3_instances=true; print_v2_instances=true; print_v_unknown_instances=true

help_mode=false; quiet_mode=false; verbose_mode=false
local_opts=
while getopts ":hqv23d:o:" opt; do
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
		2)
			print_v3_instances=false
			print_v_unknown_instances=false
			;;
		3)
			print_v2_instances=false
			print_v_unknown_instances=false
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
if [ "$#" -ne 1 ]; then
	echo "ERROR: $script_name found $# command-line arguments (1 required)" >&2
	exit 2
fi
registrarID=$1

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
if [ ! -f "$SHIB_IDP_NAMES_FILE" ]; then
	printf "ERROR: SHIB_IDP_NAMES_FILE does not exist: %s\n" "$SHIB_IDP_NAMES_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using SHIB_IDP_NAMES_FILE: %s\n" "$SHIB_IDP_NAMES_FILE"
if [ ! -f "$SHIB_IDP_CODES_FILE" ]; then
	printf "ERROR: SHIB_IDP_CODES_FILE does not exist: %s\n" "$SHIB_IDP_CODES_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using SHIB_IDP_CODES_FILE: %s\n" "$SHIB_IDP_CODES_FILE"
if [ ! -f "$SHIB_IDP_VERSION_LOG_FILE" ]; then
	printf "ERROR: SHIB_IDP_VERSION_LOG_FILE does not exist: %s\n" "$SHIB_IDP_VERSION_LOG_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using SHIB_IDP_VERSION_LOG_FILE: %s\n" "$SHIB_IDP_VERSION_LOG_FILE"
if [ ! -f "$SHIB_IDP_LOG_FILE" ]; then
	printf "ERROR: SHIB_IDP_LOG_FILE does not exist: %s\n" "$SHIB_IDP_LOG_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using SHIB_IDP_LOG_FILE: %s\n" "$SHIB_IDP_LOG_FILE"
if [ ! -f "$NOT_SHIB_IDP_FILE" ]; then
	printf "ERROR: NOT_SHIB_IDP_FILE does not exist: %s\n" "$NOT_SHIB_IDP_FILE" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using NOT_SHIB_IDP_FILE: %s\n" "$NOT_SHIB_IDP_FILE"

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

# source lib files (always source command_paths first)
for source_filename in $COMMAND_PATHS_FILENAME $COMPATIBLE_MKTEMP_FILENAME $MD_TOOLS_FILENAME; do
	source_file="$LIB_DIR/$source_filename"
	if [ ! -f "$source_file" ]; then
		echo "ERROR: $script_name: file does not exist: $source_file" >&2
		exit 2
	fi
	$verbose_mode && printf "$script_name sourcing lib file: %s\n" "$source_file"
	source "$source_file" >&2
	exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${script_name} failed to source script $source_file" >&2
		exit $exit_status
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

escape_special_json_chars () {
	local str="$1"
	echo "$str" | $_SED -e 's/"/\\"/g'
}

append_json_total_object () {
	/bin/cat <<- JSON_TOTAL_OBJECT
	  {
	    "heading": "$heading",
	    "value": $( printf "%d" $value )
	  }
JSON_TOTAL_OBJECT
}

print_summary_idps () {
	# begin array
	printf "[\n"

	# always emit this JSON object
	heading="Shibboleth IdPs"
	value=0
	if [ -f "$SHIB_IDP_LOG_FILE" ]; then
		value=$( /bin/cat $SHIB_IDP_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| /usr/bin/wc -l
		)
	fi
	append_json_total_object

	if [ -f "$NOT_SHIB_IDP_FILE" ]; then
		printf "  ,\n"
		heading="Non-Shibboleth IdPs"
		value=$( /bin/cat $NOT_SHIB_IDP_FILE \
			| $_GREP " $registrarID\$" \
			| /usr/bin/wc -l
		)
		append_json_total_object
	fi

	if [ -f "$SHIB_IDP_NO_ENDPOINT_FILE" ]; then
		printf "  ,\n"
		heading="IdPs With No Browser-facing Endpoint"
		value=$( /bin/cat $SHIB_IDP_NO_ENDPOINT_FILE \
			| $_GREP " $registrarID\$" \
			| /usr/bin/wc -l
		)
		append_json_total_object
	fi

	# end array
	printf "]\n"
}

print_summary_shib_idps () {
	# begin array
	printf "[\n"

	# always emit this JSON object
	heading="Shibboleth IdP V3"
	value=0
	if [ -f "$SHIB_IDP_VERSION_LOG_FILE" ]; then
		value=$( /bin/cat $SHIB_IDP_VERSION_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP -F ' SHIB3 ' \
			| /usr/bin/wc -l
		)
	fi
	append_json_total_object

	if [ -f "$SHIB_IDP_VERSION_LOG_FILE" ]; then
		heading="Shibboleth IdP V2"
		value=$( /bin/cat $SHIB_IDP_VERSION_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP -F ' SHIB2 ' \
			| /usr/bin/wc -l
		)
		if [ "$value" -gt 0 ]; then
			printf "  ,\n"
			append_json_total_object
		fi
	fi

	if [ -f "$SHIB_IDP_VERSION_LOG_FILE" ]; then
		heading="Shibboleth IdP V?"
		value=$( /bin/cat $SHIB_IDP_VERSION_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP -F ' SHIB? ' \
			| /usr/bin/wc -l
		)
		if [ "$value" -gt 0 ]; then
			printf "  ,\n"
			append_json_total_object
		fi
	fi

	if [ -f "$SHIB_IDP_LOG_FILE" ]; then
		heading="Shibboleth IdPs Not Probed"
		value=$( /bin/cat $SHIB_IDP_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP -F ' FAIL ' \
			| /usr/bin/wc -l
		)
		if [ "$value" -gt 0 ]; then
			printf "  ,\n"
			append_json_total_object
		fi
	fi

	# end array
	printf "]\n"
}

append_json_object () {
	local orgName=$( escape_special_json_chars "$orgName" )
	local displayName=$( escape_special_json_chars "$displayName" )
	local entityID=$( escape_special_json_chars "$entityID" )
	local curlExitCode=$( escape_special_json_chars "$curlExitCode" )
	local httpResponseCode=$( escape_special_json_chars "$httpResponseCode" )

	/bin/cat <<- JSON_OBJECT
	  {
	    "OrganizationName": "$orgName",
	    "DisplayName": "$displayName",
	    "entityID": "$entityID",
	    "curlExitCode": "$curlExitCode",
	    "HTTPResponseCode": "$httpResponseCode"
	  }
JSON_OBJECT
}

print_list_shib_idps () {
	n=$( echo "$entityIDs" | /usr/bin/wc -l )

	# begin output list
	printf "[\n"

	isFirstObject=true
	for entityID in $entityIDs; do
		# print leading comma unless this is the first object in the array
		if $isFirstObject; then
			isFirstObject=false
		else
			printf "  ,\n"
		fi
		
		# get the names for this IdP
		names=$( /bin/cat "$SHIB_IDP_NAMES_FILE" | $_GREP "\t$entityID\t" )
		orgName=$( echo "$names" | $_CUT -f1 )
		displayName=$( echo "$names" | $_CUT -f2 )
		
		# get the codes for this IdP
		codes=$( /bin/cat "$SHIB_IDP_CODES_FILE" | $_GREP "\t$entityID\t" )
		curlExitCode=$( echo "$codes" | $_CUT -f1 )
		httpResponseCode=$( echo "$codes" | $_CUT -f2 )
		
		append_json_object
	done

	# end output list
	printf "]\n"
}

#######################################################################
# Main processing
#######################################################################

# output files
idp_summary_file="$out_dir/local-idp-summary.json"
shib_idp_summary_file="$out_dir/local-shib-idp-summary.json"
shib_idp_v3_list_file="$out_dir/local-shib-idp-v3-list.json"
shib_idp_v2_list_file="$out_dir/local-shib-idp-v2-list.json"
shib_idp_ver_unknown_list_file="$out_dir/local-shib-idp-ver-unknown-list.json"
shib_idp_not_probed_list_file="$out_dir/local-shib-idp-not-probed-list.json"

# clean up
/bin/rm -f "$idp_summary_file"
/bin/rm -f "$shib_idp_summary_file"
/bin/rm -f "$shib_idp_v3_list_file"
/bin/rm -f "$shib_idp_v2_list_file"
/bin/rm -f "$shib_idp_ver_unknown_list_file"
/bin/rm -f "$shib_idp_not_probed_list_file"

# print summary of IdPs
$verbose_mode && printf "$script_name printing file: %s\n" "$idp_summary_file"
print_summary_idps > "$idp_summary_file"

# print summary of Shib IdPs
$verbose_mode && printf "$script_name printing file: %s\n" "$shib_idp_summary_file"
print_summary_shib_idps > "$shib_idp_summary_file"

# print one or more lists of Shib IdPs
if $print_v3_instances; then
	# print list of Shib IdPs running V3
	$verbose_mode && printf "$script_name printing file: %s\n" "$shib_idp_v3_list_file"
	entityIDs=$( /bin/cat "$SHIB_IDP_VERSION_LOG_FILE" \
		| $_GREP " $registrarID\$" \
		| $_GREP -F ' SHIB3 ' \
		| $_CUT -f5 -d" " | $_SORT | $_UNIQ
	)
	if [ -n "$entityIDs" ]; then
		print_list_shib_idps > "$shib_idp_v3_list_file"
	fi
fi
if $print_v2_instances; then
	# print list of Shib IdPs running V2
	$verbose_mode && printf "$script_name printing file: %s\n" "$shib_idp_v2_list_file"
	entityIDs=$( /bin/cat "$SHIB_IDP_VERSION_LOG_FILE" \
		| $_GREP " $registrarID\$" \
		| $_GREP -F ' SHIB2 ' \
		| $_CUT -f5 -d" " | $_SORT | $_UNIQ
	)
	if [ -n "$entityIDs" ]; then
		print_list_shib_idps > "$shib_idp_v2_list_file"
	fi
fi
if $print_v_unknown_instances; then
	# print list of Shib IdPs running an unknown version
	$verbose_mode && printf "$script_name printing file: %s\n" "$shib_idp_ver_unknown_list_file"
	entityIDs=$( /bin/cat "$SHIB_IDP_VERSION_LOG_FILE" \
		| $_GREP " $registrarID\$" \
		| $_GREP -F ' SHIB? ' \
		| $_CUT -f5 -d" " | $_SORT | $_UNIQ
	)
	if [ -n "$entityIDs" ]; then
		print_list_shib_idps > "$shib_idp_ver_unknown_list_file"
	fi
fi
if true; then
	# print list of Shib IdPs that were not probed
	$verbose_mode && printf "$script_name printing file: %s\n" "$shib_idp_not_probed_list_file"
	entityIDs=$( /bin/cat "$SHIB_IDP_LOG_FILE" \
		| $_GREP " $registrarID\$" \
		| $_GREP -F ' FAIL ' \
		| $_CUT -f5 -d" " | $_SORT | $_UNIQ
	)
	if [ -n "$entityIDs" ]; then
		print_list_shib_idps > "$shib_idp_not_probed_list_file"
	fi
fi

exit 0
