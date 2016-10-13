<?xml version="1.0" encoding="UTF-8"?>
<!--

	This XSL stylesheet takes a SAML 2.0 entity descriptor as input, 
	and then outputs the following tab-delimited text:
	
	  entityID DisplayName OrganizationName registrarID

	Note: This script uses OrganizationName instead of OrganizationDisplayName
	since the latter is often misused (for discovery purposes) in metadata.
-->
<xsl:stylesheet version="1.0"
	xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:md="urn:oasis:names:tc:SAML:2.0:metadata"
	xmlns:mdrpi="urn:oasis:names:tc:SAML:metadata:rpi"
	xmlns:mdui="urn:oasis:names:tc:SAML:metadata:ui">

	<!-- Output is plain text -->
	<xsl:output method="text"/>

	<xsl:template match="/">
		<xsl:value-of select="/md:EntityDescriptor/@entityID"/>	
		<xsl:text>&#x09;</xsl:text>
		<xsl:value-of select="normalize-space(/md:EntityDescriptor/md:IDPSSODescriptor/md:Extensions/mdui:UIInfo/mdui:DisplayName[@xml:lang='en'])"/>
		<xsl:text>&#x09;</xsl:text>
		<xsl:value-of select="normalize-space(/md:EntityDescriptor/md:Organization/md:OrganizationName[@xml:lang='en'])"/>
		<xsl:text>&#x09;</xsl:text>
		<xsl:value-of select="/md:EntityDescriptor/md:Extensions/mdrpi:RegistrationInfo/@registrationAuthority"/>
		<xsl:text>&#x0a;</xsl:text>
	</xsl:template>

	<xsl:template match="text()">
		<!-- do nothing -->
	</xsl:template>
</xsl:stylesheet>
