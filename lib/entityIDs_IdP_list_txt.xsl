<?xml version="1.0" encoding="UTF-8"?>
<!--
	Copyright 2016-2017 Internet2

	Licensed under the Apache License, Version 2.0 (the "License");
	you may not use this file except in compliance with the License.
	You may obtain a copy of the License at

		http://www.apache.org/licenses/LICENSE-2.0

	Unless required by applicable law or agreed to in writing, software
	distributed under the License is distributed on an "AS IS" BASIS,
	WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
	See the License for the specific language governing permissions and
	limitations under the License.
-->
<!--
	entityIDs_IdP_list_txt.xsl
	
	An XSL stylesheet that takes a SAML 2.0 metadata file and lists the 
	IdP entityIDs as plain text, one per line. If there is a stringparam 
	(registrationAuthority) on the command line, the list of entityIDs is 
	constrained to that registrar, otherwise all IdP entityIDs are listed.
	
	BUG: Does not handle top-level mdrpi:RegistrationInfo elements:
	md:EntitiesDescriptor/md:Extensions/mdrpi:RegistrationInfo
-->
<xsl:stylesheet version="1.0"
	xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:md="urn:oasis:names:tc:SAML:2.0:metadata"
	xmlns:mdrpi="urn:oasis:names:tc:SAML:metadata:rpi">

	<xsl:param name="registrationAuthority"/>
	
	<!-- output is plain text -->
	<xsl:output method="text"/>

    <xsl:template match="/">
    
		<xsl:choose>
		
			<!-- if there is no command-line paramter, default to all IdPs -->
			<xsl:when test="not($registrationAuthority) or $registrationAuthority = ''">
				<xsl:for-each select="//md:EntityDescriptor[md:IDPSSODescriptor]">
					<xsl:value-of select="@entityID"/>
					<xsl:text>&#x0a;</xsl:text>
				</xsl:for-each>
			</xsl:when>
			
			<!-- if there is a command-line paramter, use it -->
			<xsl:otherwise>
				<xsl:for-each select="
					//md:EntityDescriptor[
						md:IDPSSODescriptor
						and
						md:Extensions/mdrpi:RegistrationInfo[
							@registrationAuthority=$registrationAuthority
						]
					]
				">
					<xsl:value-of select="@entityID"/>
					<xsl:text>&#x0a;</xsl:text>
				</xsl:for-each>
			</xsl:otherwise>
			
		</xsl:choose>
		
    </xsl:template>

	<xsl:template match="text()">
		<!-- do nothing -->
	</xsl:template>
</xsl:stylesheet>
