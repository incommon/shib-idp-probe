#!/bin/bash

#######################################################################
# Copyright 2015--2017 Internet2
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

script_version="2.3"
user_agent_string="Shibboleth IdP Probe ${script_version}"

#######################################################################
# help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	${user_agent_string}

	Given a list of entityIDs and a metadata source, probe each entity
	and determine which of the entityIDs correspond to Shibboleth IdP 
	deployments. For each such deployment, determine whether it is based
	on Shibboleth IdP V2 or V3 software.
	
	This script ignores non-IdPs. Non-Shibboleth IdPs are also ignored. 
	This script probes Shibboleth IdP deployments only.

	Usage: ${0##*/} [-hvq] [-t CONNECT_TIME [-m MAX_TIME]] [-r MAX_REDIRS] [-f MD_PATH] [-d OUT_DIR] [ID ...]
	
	The script optionally takes a sequence of identifiers on the command
	line. If none are given, the script takes its input from stdin.
	
	The script iterates over all input identifiers. For each identifier, 
	entity metadata is checked to make sure it contains an IdP role. 
	If so, an SSO endpoint is chosen, either a SAML2 HTTP-Redirect
	endpoint, a SAML2 HTTP-POST endpoint, or the proprietary Shibboleth 
	SSO endpoint, in that order. Using the chosen endpoint, the script 
	determines if the IdP is a Shibboleth IdP. If so, the endpoint is 
	probed for liveness. If this initial probe fails, we conclude that 
	the IdP is running an unknown version of the Shibboleth IdP software. 
	No further processing is performed.

	If the initial probe indicates the endpoint is live, probe the 
	well-known Shibboleth IdP V2 Status endpoint. If the HTTP response 
	code is 200 and the response body starts with "ok", then we know the 
	IdP is a V2 IdP. If, OTOH, the response code is 404, it is likely the 
	IdP is a V3 IdP (since V3 has no such Status endpoint). In all other 
	cases, the result is inconclusive and we conclude the IdP is running 
	an unknown Shibboleth version.

	Options:
	   -h      Display this message
	   -v      Write verbose messages to stdout
	   -q      Run quietly (i.e., write no messages to stdout/stderr)
	   -t      Time (in secs) allotted to connect to the host
	   -m      Maximum time (in secs) allotted to a complete probe
	   -r      Maximum number of HTTP redirects followed
	   -f      Path to a local metadata file
	   -c      Path to a custom config file
	   -d      Path to an output directory

	Option -h is mutually exclusive of all other options. Options
	-q and -v are mutually exclusive of each other.

	The argument of the -t option is the TCP connect time, that is, 
	the time (in secs) allotted to obtain a TCP connection. The
	default connect time is specified in a config file.
	
	Note that the TCP connect time includes the time it takes to  
	perform a DNS name lookup. Since the latter is unconstrained, 
	it may consume all available TCP connect time. Thus the TCP 
	connect time should be kept small (on the order of a few seconds) 
	since larger values will slow this script considerably.

	The argument of the -m option is the maximum total time (in secs)
	allotted to each probe. A reasonable value is a few seconds
	beyond the TCP connect time. Any value less than the TCP connect
	time causes the script to immediately fail. The default value of
	this option is specified in a config file.
	
	For best results, the script follows redirects. The argument of
	the -r option is the maximum number of redirects followed. The
	default value of this option is specified in a config file.
	
	Option -f specifies a file argument (MD_PATH), the absolute path 
	to a local SAML metadata file. The script searches this file for a 
	corresponding entity descriptor as it processes each identifier.
	If the -f option is omitted, the script requests metadata just-
	in-time from a metadata query server (i.e., a server that conforms
	to the Metadata Query Protocol). The base URL of the metadata
	query server is specified in a config file.
	
	CONFIGURATION
	
	The script reads a file of config parameters. The config file is
	loaded from the following file location:
	
	  $config_file
	
	As a result of reading the config file, the following config 
	parameters are initialized:
	
	  MDQ_BASE_URL=$MDQ_BASE_URL
	  CONNECT_TIMEOUT_DEFAULT=$CONNECT_TIMEOUT_DEFAULT
	  MAX_REDIRS_DEFAULT=$MAX_REDIRS_DEFAULT
	  SAML2_SP_ENTITY_ID=$SAML2_SP_ENTITY_ID
	  SAML2_SP_ACS_URL=$SAML2_SP_ACS_URL
	  SAML2_SP_ACS_BINDING=$SAML2_SP_ACS_BINDING
	  SAML1_SP_ENTITY_ID=$SAML1_SP_ENTITY_ID
	  SAML1_SP_ACS_URL=$SAML1_SP_ACS_URL
	  SAML1_SP_ACS_BINDING=$SAML1_SP_ACS_BINDING
	  
	The MDQ_BASE_URL is the base URL of a metadata query server 
	(i.e., a server that conforms to the Metadata Query Protocol). 
	The base URL is used to construct an MDQ request URL, which the 
	script uses to request entity metadata just-in-time. To use a
	metadata file in the file system, specify the -f option on the
	command line.
	
	The CONNECT_TIMEOUT_DEFAULT is the default maximum TCP connect 
	time. To override the default on the fly, specify the -t option 
	on the command line.
	
	The MAX_REDIRS_DEFAULT is the default maximum number of redirects 
	followed. To override the default on the fly, specify the -r option 
	on the command line.
	
	The three SAML2_SP parameters define a SAML2 SP, that is, an SP
	with one or more SAML2 browser-facing endpoints in metadata. The 
	SAML2 AuthnRequest transmitted to the IdP contains the values of 
	these parameters. Note: An IdP reacts differently to requests 
	from different SPs. Changing the values of these parameters may
	produce different results.
	
	Similarly, the three SAML1_SP parameters define a SAML1 SP, that
	is, an SP with a SAML1 browser-facing endpoint in metadata. (Any
	given SP may support both SAML2 and SAML1, in which case the
	SAML1_SP_ENTITY_ID config parameter may be identical to the
	SAML2_SP_ENTITY_ID parameter.)
	
	Typically the SAML2_SP and SAML1_SP config parameters correspond
	to actual SPs that the IdP trusts, that is, for which the IdP has
	consumed metadata. This is not strictly necessary, however. These 
	config parameters may be intentionally bogus in order to test the 
	resulting IdP response.
	
	LIBRARY
	
	The required environment variable LIB_DIR specifies a directory 
	containing at least the following library files, which act as 
	helper scripts for ${0##*/}:

	$LIB_FILENAMES
	
	STANDARD OUTPUT
	
	By default, the script outputs an abbreviated log to stdout 
	(but this may be suppressed by use of the -q option). There 
	is one line of output for every Status URL probed. A line of
	standard output has the following space-delimited fields:

	  1) code: a curl error code
	  2) output: a curl output string
	  3) statusURL: the URL of a Shibboleth IdP V2 Status endpoint
	  4) SHIBV: Shibboleth version indicator

	  See the curl man page (http://linux.die.net/man/1/curl) for a
	  brief description of possible error codes. 
	  
	  The curl output string has the following format:

	  redirects:9;response:999;dns:9.999;tcp:9.999;ssl:9.999;total:9.999

	  The redirects in the output string are the number of HTTP redirects 
	  followed by this script. The response is the ultimate HTTP response 
	  code. If the HTTP exchange does not complete, the HTTP response will 
	  be 000 by convention. The remaining four values in the output string 
	  are times (in secs) computed by curl:

	  dns is the elapsed time up to and including the DNS lookup
	    (curl time_namelookup variable)
	  tcp is the elapsed time up to and including the TCP connection
	    (curl time_connect variable)
	  ssl is the elapsed time up to and including the SSL exchange
	    (curl time_appconnect variable) (only curl 7.19.0 and later)
	  total is the total elapsed time of the probe
	    (curl time_total variable)

	  See the curl man page (curl --write-out option) for detailed 
	  explanations of these timings.
	  
	  The statusURL is the computed URL of the Shibboleth V2 Status 
	  endpoint. It is computed on-the-fly from a browser-facing endpoint 
	  location in metadata.
	  
	  The Shibboleth version indicator (SHIBV) takes on one of three 
	  values: SHIB2, SHIB3, or SHIB?. These strings indicate Shibboleth
	  IdP V2, Shibboleth IdP V3, or an unknown version of the Shibboleth
	  IdP software, respectively.
	  
	  Note: This script detects Shibboleth IdP V2 deployments with very
	  high probability, that is, there is little or no chance of a false
	  positive. However, some V2 deployments may evade this script (for
	  various reasons) and thus be reported as "SHIB?". Similarly, the
	  script detects Shibboleth IdP V3 deployments with high probability,
	  but there is a small chance of a false positive due to misconfigured 
	  software.
	  
	OUTPUT FILES
	
	The script writes a number of output files if (and only if) the 
	-d option is specified on the command line. The output files are 
	written to the directory specified by option argument OUT_DIR.

	${NOT_SHIB_IDP_FILENAME}
	
	  A list of non-Shibboleth IdPs in the input, determined by inspecting 
	  a browser-facing SAML endpoint location in metadata. Such IdPs are 
	  not probed by this script.
	  
	  A line in the output file has the following space-delimited fields:

	  1) location: an endpoint location in metadata
	  2) entityID: the entityID of the IdP
	  3) registrarID: the registrar ID

	  The location field corresponds to an HTTP endpoint in metadata. 
	  The location is used to identify the IdP software. An IdP that 
	  ends up in this output file is determined by the script to NOT 
	  be a Shibboleth IdP.
	  
	  The entityID is the name of the IdP. An entityID is an arbitrary URI, 
	  as given by the entityID XML attribute on the <md:EntityDescriptor> 
	  element in SAML metadata.

	  The registrarID is the name of the registrar that registered the IdP
	  metadata in the first place. By convention, a registrarID is an
	  arbitrary URI, as given by the registrationAuthority XML attribute
	  on the <mdrpi:RegistrationInfo> extension element in SAML metadata. 
	  Since the latter element is optional in metadata, this field may be 
	  NULL in the log file.

	${SHIB_IDP_LOG_FILENAME}
	
	  A complete list of the Shibboleth IdPs in the input, determined 
	  by inspecting a browser-facing SAML endpoint location in metadata. 
	  All such IdPs undergo an intial probe to determine if further 
	  probing is warranted.

	  A line in the output file has the following space-delimited fields:
	  
	  1) code: a curl error code
	  2) output: a curl output string
	  3) location: an endpoint location in metadata
	  4) entityID: the entityID of the Shibboleth IdP
	  5) registrarID: the registrar ID

	  The code and output fields are the same as those printed to stdout.
	  The remaining fields are the same as in the previous output file. 
	  
	${SHIB_IDP_STATUS_LOG_FILENAME}
	
	  All Shibboleth IdPs that successfully respond to the initial probe 
	  recorded in the previous log file are further probed at the assumed 
	  Status URL. The result of this second probe determines the software 
	  version of the Shibboleth IdP.

	  A line in the output file has the following space-delimited fields:
	  
	  1) code: a curl error code
	  2) output: a curl output string
	  3) statusURL: the URL of a Shibboleth IdP V2 Status endpoint
	  4) entityID: the entityID of the Shibboleth IdP
	  5) registrarID: the registrar ID

	  The code, output, and statusURL fields are the same as those 
	  printed to stdout.
	  
	  The entityID and registrarID fields are the same as in the previous 
	  output file.

	${SHIB_IDP_V3_LIST_FILENAME}
	
	  A list of all IdPs running the Shibboleth IdP V3 software.

	  A line in the output file has the following tab-delimited fields:
	  
	  1) errorCode: a curl error code
	  2) responseCode: an HTTP response code
	  3) statusURL: the URL of a Shibboleth IdP V2 Status endpoint
	  4) entityID: the entityID of the Shibboleth IdP
	  5) displayName: the IdP DisplayName in metadata
	  6) orgName: the OrganizationName in metadata
	  7) registrarID: the registrar ID

	  The errorCode is a curl error code as before. The responseCode is
	  the HTTP response code received by probing the statusURL. In this
	  case, the errorCode and responseCode are 0 and 404, respectively.
	  This is how we know the IdP is running the Shibboleth IdP V3 
	  software.
	  
	  The entityID, displayName, orgName, and registrarID fields are taken
	  directly from metadata. Consumers of this file use this metadata for
	  reporting purposes.

	${SHIB_IDP_V2_LIST_FILENAME}
	
	  A list of all IdPs running the Shibboleth IdP V2 software.

	  A line in the output file has the following tab-delimited fields:
	  
	  1) errorCode: a curl error code
	  2) responseCode: an HTTP response code
	  3) statusURL: the URL of a Shibboleth IdP V2 Status endpoint
	  4) entityID: the entityID of the Shibboleth IdP
	  5) displayName: the IdP DisplayName in metadata
	  6) orgName: the OrganizationName in metadata
	  7) registrarID: the registrar ID

	  The errorCode and the responseCode are the same as in the previous
	  output file. In this case, however, the errorCode and responseCode 
	  are 0 and 200, respectively. Since the IdP responded with "ok" 
	  (which is not recorded in the output file), we know the IdP is 
	  running the Shibboleth IdP V2 software.
	  
	  The entityID, displayName, orgName, and registrarID fields are the
	  same as in the previous output file.

	${SHIB_IDP_V_UNKNOWN_LIST_FILENAME}
	
	  A list of all IdPs running an unknown version of the Shibboleth 
	  IdP software.

	  A line in the output file has the following tab-delimited fields:
	  
	  1) errorCode: a curl error code
	  2) responseCode: an HTTP response code
	  3) lastURL: the last URL probed by the script
	  4) entityID: the entityID of the Shibboleth IdP
	  5) displayName: the IdP DisplayName in metadata
	  6) orgName: the OrganizationName in metadata
	  7) registrarID: the registrar ID

	  The errorCode and the responseCode are the same as in the previous
	  output file. Their values correspond to the lastURL probed by the
	  script. There are two possible cases.
	  
	  In the best case scenario, the lastURL will be the URL of a 
	  Shibboleth IdP V2 Status endpoint (as in the previous two output 
	  files). In this case, the initial probe succeeds but the second 
	  probe (at the Status endpoint) is inconclusive. This usually
	  indicates an unexpected configuration issue at the IdP.
	  
	  In the worst case scenario, the lastURL will be the endpoint
	  location taken from metadata. In this case, the initial probe
	  fails, which precludes further probing. This indicates a 
	  potentially serious issue at the IdP.
	  
	  The entityID, displayName, orgName, and registrarID fields are the
	  same as in the previous output file.

	Examples: ${0##*/} -h
	          ${0##*/} -t ${CONNECT_TIMEOUT_DEFAULT} -m ${max_time_default} \$id
	          cat \$id_file | ${0##*/} -v -t 4 -m 6
	          ${0##*/} -q -f /path/to/md_file.xml \$id1 \$id2 \$id3

	Note that the second example above is the same as no options at all.
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_bin=${0%/*}  # equivalent to dirname $0
script_name=${0##*/}  # equivalent to basename $0

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: LIB_DIR does not exist: $LIB_DIR" >&2
	exit 2
fi

# library filenames (always list command_paths first)
LIB_FILENAMES="command_paths.sh
compatible_mktemp.sh
http_tools.sh
md_tools.sh
saml_tools.sh
config_tools.sh"

# source lib files
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	if [ ! -f "$lib_file" ]; then
		echo "ERROR: $script_name: lib file does not exist: $lib_file" >&2
		exit 2
	fi
	source "$lib_file"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to source lib file ($status_code) $lib_file" >&2
		exit 2
	fi
done

# If env var TMPDIR exists, use it; otherwise 
# create a new TMPDIR and use that instead.
if [ -z "$TMPDIR" ] || [ ! -d "$TMPDIR" ]; then
	# create temporary directory
	TMPDIR="$( make_temp_file -d )"
	if [ ! -d "$TMPDIR" ] ; then
		printf "ERROR: $script_name unable to create temporary dir\n" >&2
		exit 2
	fi
fi

# use TMPDIR directory (remove trailing slash)
tmp_dir="${TMPDIR%%/}/probe_shib_idps_$$"

# every run of this script gets its own subdir
if [ -d "$tmp_dir" ]; then
	echo "ERROR: $script_name: directory already exists: $tmp_dir" >&2
	exit 2
fi

# create temporary subdirectory
/bin/mkdir "$tmp_dir"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to create tmp dir ($status_code) $tmp_dir" >&2
	exit 2
fi

log_file="$tmp_dir/main_log.txt"

# delayed logging
printf "$script_name using source lib directory: %s\n" "$LIB_DIR" >> "$log_file"
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	printf "$script_name sourced lib file: %s\n" "$lib_file" >> "$log_file"
done

# default config file
config_file="${script_bin}/.config_shib_idp_probe.sh"

# load config file
load_config -v "$config_file" >> "$log_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to load $config_file" >&2
	exit 2
fi

# validate config parameters
validate_config -v >> "$log_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to verify $config_file" >&2
	exit 2
fi

# output filenames
NOT_SHIB_IDP_FILENAME="idps-not-shib.txt"
SHIB_IDP_LOG_FILENAME="idps-shib-log.txt"
SHIB_IDP_STATUS_LOG_FILENAME="idps-shib-status-log.txt"
SHIB_IDP_V3_LIST_FILENAME="idps-shib-v3-list.txt"
SHIB_IDP_V2_LIST_FILENAME="idps-shib-v2-list.txt"
SHIB_IDP_V_UNKNOWN_LIST_FILENAME="idps-shib-v-unknown-list.txt"
ERROR_LOG_FILENAME="error-log.txt"
COMPATIBILITY_SCRIPT_FILENAME="compatibility.sh"

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; quiet_mode=false; verbose_mode=false
md_file_mode=false
local_opts=
while getopts ":hvqt:m:r:f:d:" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		v)
			quiet_mode=false
			verbose_mode=true
			local_opts="$local_opts -$opt"
			;;
		q)
			quiet_mode=true
			verbose_mode=false
			#local_opts="$local_opts -$opt"
			;;
		t)
			connect_timeout="$OPTARG"
			;;
		m)
			max_time="$OPTARG"
			;;
		r)
			max_redirs="$OPTARG"
			;;
		f)
			md_file_mode=true
			md_path="$OPTARG"
			;;
		d)
			OUT_DIR="$OPTARG"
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

# redirect stdout to the bit bucket (stderr below)
$quiet_mode && exec 1>/dev/null

# determine the output directory
if [ -z "$OUT_DIR" ]; then
	DO_NOT_PRINT_FILES=true
	$verbose_mode && printf "$script_name not printing output files\n"
	# redirect stderr to the bit bucket
	$quiet_mode && exec 2>/dev/null
else
	DO_NOT_PRINT_FILES=false
	# create the dir if necessary
	if [ -d "$OUT_DIR" ]; then
		$verbose_mode && printf "$script_name using output dir: %s\n" "$OUT_DIR"
	else
		$verbose_mode && printf "$script_name creating output dir: %s\n" "$OUT_DIR"
		/bin/mkdir "$OUT_DIR"
		exit_status=$?
		if [ $exit_status -ne 0 ]; then
			echo "ERROR: $script_name failed to create out dir ($exit_status) $OUT_DIR" >&2
			exit 2
		fi
	fi
	# redirect stderr to a file
	#$quiet_mode && exec 2>"$ERROR_LOG_FILE"
fi

# check mutual consistency of timeout options
if [ -n "$max_time" -a -z "$connect_timeout" ]; then
	echo "ERROR: $script_name: the -m option requires the presence of the -t option" >&2
	exit 2
fi

# use default connect timeout if necessary
[ -z "$connect_timeout" ] && connect_timeout=$CONNECT_TIMEOUT_DEFAULT

# check reasonableness of connect timeout
if [ "$connect_timeout" -le 0 ] ; then
	echo "ERROR: $script_name: connect timeout ($connect_timeout) must be a positive integer" >&2
	exit 2
fi

# compute max time if necessary
[ -z "$max_time" ] && max_time=$(( connect_timeout + 2))

# check reasonableness of max time
if [ "$max_time" -le "$connect_timeout" ]; then
	echo "ERROR: $script_name: max time ($max_time) must be greater than the connect timeout ($connect_timeout)" >&2
	exit 2
fi

# use default max number of redirects if necessary
[ -z "$max_redirs" ] && max_redirs=$MAX_REDIRS_DEFAULT

# check reasonableness of max number of redirects
if [ "$max_redirs" -le 0 ] ; then
	echo "ERROR: $script_name: max number of redirects ($max_redirs) must be a positive integer" >&2
	exit 2
fi

# determine the metadata source
if $md_file_mode; then
	if [ -z "$md_path" ]; then
		echo "ERROR: $script_name: option -f requires an argument" >&2
		exit 2
	fi
	if [ ! -f "$md_path" ]; then
		echo "ERROR: $script_name: file does not exist: $md_path" >&2
		exit 2
	fi
fi

if $verbose_mode; then
	printf "$script_name using connect timeout: %d secs\n" $connect_timeout
	printf "$script_name using max time: %d secs\n" $max_time
	printf "$script_name using max redirects: %d\n" $max_redirs
	
	$md_file_mode && printf "$script_name using metadata file: %s\n" $md_path
fi

#####################################################################
# Initialization
#####################################################################

# temp file  TODO: store each response separately?
HTTP_RESPONSE_FILE="${tmp_dir}/http_response.txt"

# read the input into a temporary file
IN_FILE="${tmp_dir}/tmp_entityids_in_$$.txt"
shift $(( OPTIND - 1 ))
if [ "$#" -gt 0 ]; then
	# read input from the command line
	while (( "$#" )); do
		# copy command-line arg into the temp file
		echo "$1" >> "$IN_FILE"
		shift
	done
else
	# read input from stdin
	/bin/cat - > "$IN_FILE"
fi
$verbose_mode && printf "$script_name processing temp input file: %s\n" "$IN_FILE"

# for downstream functions with the same options
curl_opts="-t $connect_timeout"
curl_opts="$curl_opts -m $max_time"
curl_opts="$curl_opts -r $max_redirs"
printf "$script_name using curl options: %s\n" "$curl_opts" >> "$log_file"

# for local curl processes
local_curl_opts="--silent --insecure --tlsv1"
local_curl_opts="$local_curl_opts --connect-timeout $connect_timeout"
local_curl_opts="$local_curl_opts --max-time $max_time"
local_curl_opts="$local_curl_opts --location --max-redirs $max_redirs"
printf "$script_name using local curl options: %s\n" "$local_curl_opts" >> "$log_file"

#####################################################################
# Output functions
#####################################################################

init_out_files () {
	$DO_NOT_PRINT_FILES && return
	
	# output files
	NOT_SHIB_IDP_FILE="$OUT_DIR/$NOT_SHIB_IDP_FILENAME"
	SHIB_IDP_LOG_FILE="$OUT_DIR/$SHIB_IDP_LOG_FILENAME"
	SHIB_IDP_STATUS_LOG_FILE="$OUT_DIR/$SHIB_IDP_STATUS_LOG_FILENAME"
	SHIB_IDP_V3_LIST_FILE="$OUT_DIR/$SHIB_IDP_V3_LIST_FILENAME"
	SHIB_IDP_V2_LIST_FILE="$OUT_DIR/$SHIB_IDP_V2_LIST_FILENAME"
	SHIB_IDP_V_UNKNOWN_LIST_FILE="$OUT_DIR/$SHIB_IDP_V_UNKNOWN_LIST_FILENAME"
	ERROR_LOG_FILE="$OUT_DIR/$ERROR_LOG_FILENAME"
	COMPATIBILITY_SCRIPT_FILE="$OUT_DIR/$COMPATIBILITY_SCRIPT_FILENAME"
	
	# clean up from last time if necessary
	/bin/rm -f "$NOT_SHIB_IDP_FILE"
	/bin/rm -f "$SHIB_IDP_LOG_FILE"
	/bin/rm -f "$SHIB_IDP_STATUS_LOG_FILE"
	/bin/rm -f "$SHIB_IDP_CODES_FILE"
	/bin/rm -f "$SHIB_IDP_V3_LIST_FILE"
	/bin/rm -f "$SHIB_IDP_V2_LIST_FILE"
	/bin/rm -f "$SHIB_IDP_V_UNKNOWN_LIST_FILE"
	/bin/rm -f "$ERROR_LOG_FILE"

	# redirect stderr to a file
	if $quiet_mode; then
		$_TOUCH "$ERROR_LOG_FILE"
		exec 2>"$ERROR_LOG_FILE"
	fi

	# output cross-script compatibility info
	$verbose_mode && printf "$script_name writing compatibility file: %s\n" "$COMPATIBILITY_SCRIPT_FILE"
	/bin/cat <<- COMPATIBILITY_SCRIPT > $COMPATIBILITY_SCRIPT_FILE
	# the following var may be nonempty
	MD_PATH=$md_path
	
	# output files
	NOT_SHIB_IDP_FILE=$NOT_SHIB_IDP_FILE
	SHIB_IDP_LOG_FILE=$SHIB_IDP_LOG_FILE
	SHIB_IDP_STATUS_LOG_FILE=$SHIB_IDP_STATUS_LOG_FILE
	SHIB_IDP_V3_LIST_FILE=$SHIB_IDP_V3_LIST_FILE
	SHIB_IDP_V2_LIST_FILE=$SHIB_IDP_V2_LIST_FILE
	SHIB_IDP_V_UNKNOWN_LIST_FILE=$SHIB_IDP_V_UNKNOWN_LIST_FILE
	ERROR_LOG_FILE=$ERROR_LOG_FILE
	
	# temporary output directory
	tmp_dir="$tmp_dir"
COMPATIBILITY_SCRIPT
}

print_not_shib_idp_log () {
	$DO_NOT_PRINT_FILES && return

	# command-line arguments
	local location
	local entityID
	local registrarID

	# command-line options
	local out_file

	# process command-line options (if any)
	local OPTARG
	local OPTIND
	local opt
	while getopts ":f:" opt; do
		case $opt in
			f)
				out_file="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done
	
	shift $(( OPTIND - 1 ))
	
	location=$1
	entityID=$2
	registrarID=$3

	printf "%s %s %s\n" "$location" "$entityID" "$registrarID" >> "$out_file"
}

print_shib_idp_log () {
	$DO_NOT_PRINT_FILES && return
	
	# command-line arguments
	local errorCode
	local outputString
	local location
	local entityID
	local registrarID
	
	# command-line options
	local out_file

	# process command-line options (if any)
	local OPTARG
	local OPTIND
	local opt
	while getopts ":f:" opt; do
		case $opt in
			f)
				out_file="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done
	
	shift $(( OPTIND - 1 ))
	
	errorCode=$1
	outputString=$2
	location=$3
	entityID=$4
	registrarID=$5
	
	printf "%s %s %s " $errorCode $outputString $location >> "$out_file"
	printf "%s %s\n" $entityID $registrarID >> "$out_file"
}

print_shib_idp_list () {
	$DO_NOT_PRINT_FILES && return
	
	# command-line arguments
	local errorCode
	local responseCode
	local location
	local entityID
	local displayName
	local orgName
	local registrarID
	
	# command-line options
	local out_file

	# process command-line options (if any)
	local OPTARG
	local OPTIND
	local opt
	while getopts ":f:" opt; do
		case $opt in
			f)
				out_file="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done
	
	shift $(( OPTIND - 1 ))
	
	errorCode=$1
	responseCode=$2
	location=$3
	entityID=$4
	displayName="$5"
	orgName="$6"
	registrarID=$7
	
	printf "%s\t%s\t%s\t" $errorCode $responseCode $location >> "$out_file"
	printf "%s\t%s\t%s\t%s\n" $entityID "$displayName" "$orgName" $registrarID >> "$out_file"
}

#####################################################################
# Helper functions
#####################################################################

# depends on:
#   md_tools.sh
#   http_tools.sh
#   extract_entity.xsl
#
get_entity_descriptor () {

	local status_code

	# get entity metadata for this entityID
	if $md_file_mode; then
		entityDescriptor=$( getEntityFromFile -f "$md_path" $entityID )
	else
		entityDescriptor=$( getEntityFromServer -T "$tmp_dir" -u "$MDQ_BASE_URL" $entityID )
	fi
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain metadata for entity: $entityID" >&2
		[ "$status_code" -gt 1 ] && return 3
		return 1
	fi
	
	return 0
}

# depends on:
#   md_tools.sh
#   entity_endpoints_txt.xsl
#   entity_idp_names_txt.xsl
#
parse_entity_descriptor () {

	local status_code
	local names
	
	# short-circuit if this entity is not an IdP
	if ! echo "$entityDescriptor" | $_GREP -Eq '<(md:)?IDPSSODescriptor '; then
		echo "WARNING: $FUNCNAME: entity is not an IdP: $entityID" >&2
		return 1
	fi
	
	# list all the IdP SSO endpoints in the entity descriptor
	endpoints=$( echo "$entityDescriptor" \
		| listEndpoints \
		| filterEndpoints -r IDPSSODescriptor -t SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP SSO endpoints for entity: $entityID" >&2
		return 3
	fi

	# every IdP MUST have at least one SSO endpoint
	if [ -z "$endpoints" ]; then
		echo "ERROR: $FUNCNAME: entity has no IdP SSO endpoints: $entityID" >&2
		return 4
	fi

	# extract the IdP names (for logging purposes)
	names=$( echo "$entityDescriptor" | extractIdPNames )
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP names for entity: $entityID" >&2
		return 5
	fi
	
	# IdP mdui:DisplayName
	displayName=$( echo "$names" | $_CUT -f2 )
	[ -z "$displayName" ] && displayName=NULL
	
	# md:OrganizationName is best for metadata registered by InCommon
	# (admittedly, should be using md:OrganizationDisplayName instead)
	orgName=$( echo "$names" | $_CUT -f3 )
	[ -z "$orgName" ] && orgName=NULL
	
	# mdrpi:RegistrationInfo/@registrationAuthority
	registrarID=$( echo "$names" | $_CUT -f5 )
	[ -z "$registrarID" ] && registrarID=NULL
	
	return 0
}

# list of binding URIs for the loop below
binding_uris="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
urn:mace:shibboleth:1.0:profiles:AuthnRequest"

# depends on:
#   md_tools.sh
#
choose_sso_endpoint () {

	# choose a browser-facing endpoint to probe
	for binding in $binding_uris; do
		location=$( echo "$endpoints" \
			| filterEndpoints -b $binding \
			| listEndpointLocations \
			| /usr/bin/head -n 1
		)
		[ -n "$location" ] && break
	done
	
	# if there is no endpoint to probe, short-circuit the while-loop
	if [ -z "$location" ]; then
		echo "WARNING: $FUNCNAME: IdP has no suitable SSO endpoint: $entityID" >&2
		return 1
	fi
	
	# if the endpoint location does not indicate Shibboleth, short-circuit the while-loop
	if ! echo "$location" | $_GREP -Eq '/profile/.*(Redirect|POST|Shibboleth)/SSO$'; then
	
		print_not_shib_idp_log -f "$NOT_SHIB_IDP_FILE" "$location" "$entityID" "$registrarID"
		echo "INFO: $FUNCNAME: entity is not a Shibboleth IdP: $entityID"
		return 1
	fi
	
	return 0
}

# depends on:
#   saml_tools.sh
#   http_tools.sh
#
probe_sso_endpoint () {

	local output
	local status_code
	local curl_error_code
	local curl_output
	local http_response_code

	# probe the endpoint
	output=$( probe_saml_idp_endpoint $curl_opts \
		-T "$tmp_dir" \
		$location $binding SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: endpoint probe failed ($status_code): $location" >&2
		return 3
	fi
		
	curl_error_code=$( echo "$output" | $_CUT -f1 -d" " )
	curl_output=$( echo "$output" | $_CUT -f2 -d" " )

	print_shib_idp_log -f "$SHIB_IDP_LOG_FILE" \
		$curl_error_code $curl_output $location $entityID $registrarID
		
	if echo "$output" | $_GREP -Eq ';response:(000|404|302);'; then

		# output results
		http_response_code=$( echo "$curl_output" | $_SED -e 's/^.*;response:\([^;]*\).*$/\1/' )		
		print_shib_idp_list -f "$SHIB_IDP_V_UNKNOWN_LIST_FILE" \
			$curl_error_code $http_response_code $location \
			$entityID "$displayName" "$orgName" $registrarID
		
		# print interactive output (to stderr)
		echo "WARNING: $FUNCNAME: initial endpoint probe failed for IdP: $entityID" >&2
		printf "%s %s %s %s\n" "$curl_error_code" "$curl_output" "$location" FAIL >&2
		return 1
	fi
	
	return 0
}

# no dependencies
#
probe_status_endpoint () {

	#local status_code
	local statusURL
	local curl_error_code
	local curl_output
	local http_response_code
	local shibVersion
	local out_file
	
	# compute the Status URL of a typical Shibboleth V2 IdP
	#statusURL=$( echo "$location" \
	#	| $_SED -e 's/'$binding'\/SSO$//' -e 's/SAML2\/$//' -e 's/Shibboleth\/$//' -e 's/\/$/\/Status/'
	#)
	statusURL=$( echo "$location" \
		| $_SED -e 's/^\(.*\/profile\)\/.*$/\1\/Status/'
	)

	# request the Status URL
	curl_output=$( /usr/bin/curl $local_curl_opts \
		--user-agent "$user_agent_string" \
		--output "$HTTP_RESPONSE_FILE" \
		--write-out 'redirects:%{num_redirects};response:%{http_code};dns:%{time_namelookup};tcp:%{time_connect};ssl:%{time_appconnect};total:%{time_total}' \
		"$statusURL"
	)
	curl_error_code=$?

	print_shib_idp_log -f "$SHIB_IDP_STATUS_LOG_FILE" \
		$curl_error_code $curl_output $statusURL $entityID $registrarID
	
	# defaults
	shibVersion=SHIB?; out_file="$SHIB_IDP_V_UNKNOWN_LIST_FILE"

	# If the response code is 200 and the response is "ok", then the IdP is a 
	# a Shibboleth V2 IdP. Otherwise, if the response code is 404, then the 
	# IdP is probably a Shibboleth V3 IdP. All other results are indeterminate.
	http_response_code=$( echo "$curl_output" | $_SED -e 's/^.*;response:\([^;]*\).*$/\1/' )
	if [[ "$http_response_code" == 200 ]]; then
		if /bin/cat "$HTTP_RESPONSE_FILE" | /usr/bin/head -n 1 | $_GREP -q '^ok'; then
			shibVersion=SHIB2; out_file="$SHIB_IDP_V2_LIST_FILE"
		fi
	elif [[ "$http_response_code" == 404 ]]; then
		shibVersion=SHIB3; out_file="$SHIB_IDP_V3_LIST_FILE"
	fi

	# output results
	print_shib_idp_list -f "$out_file" \
		$curl_error_code $http_response_code $statusURL \
		$entityID "$displayName" "$orgName" $registrarID

	# print interactive output
	printf "%s %s %s %s\n" "$curl_error_code" "$curl_output" "$statusURL" "$shibVersion"
	
	return
}

#####################################################################
# Main processing
#####################################################################

init_out_files

if $verbose_mode; then
	num_entityIDs=$( /bin/cat $IN_FILE | /usr/bin/wc -l )
	printf "$script_name processing %d entityIDs\n" $num_entityIDs
fi

# Given a list of entityIDs, iterate over each entityID as follows:
#
#   1. Get entity metadata
#   2. Parse entity metadata
#   3. Choose a browser-facing SSO endpoint
#   4. If the IdP is a Shibboleth IdP, probe the SSO endpoint
#   5. If the initial probe is successful, probe the Status endpoint
#
# Note that only Shibboleth IdP V2 has such a Status endpoint. 
# Thus the script is able to distinguish Shibboleth IdP V2 
# deployments with high probability. If the IdP responds to the 
# Status probe with 404 Not Found, the IdP is very likely an 
# instance of Shibboleth IdP V3 (since V3 and later versions
# do not have a Status endpoint).
#
/bin/cat $IN_FILE | while read entityID; do
	
	# if status_code > 1, a fatal error occurred
	
	# get entity metadata
	get_entity_descriptor
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# parse entity metadata
	parse_entity_descriptor
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# choose a suitable browser-facing SSO endpoint
	choose_sso_endpoint
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# probe the SSO endpoint
	probe_sso_endpoint
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# probe the Status endpoint
	probe_status_endpoint
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
		
done

exit
