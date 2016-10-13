<?xml version="1.0" encoding="UTF-8"?>
<!--
	extract_IdP_entityIDs.xsl
	
	XSL stylesheet that takes a SAML 2.0 metadata file and extracts
	the IdP entityIDs as plain text.
-->
<xsl:stylesheet version="1.0"
	xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:md="urn:oasis:names:tc:SAML:2.0:metadata"
	xmlns:xs="http://www.w3.org/2001/XMLSchema"
	xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
	exclude-result-prefixes="xs md">

	<!-- Output is plain text -->
	<xsl:output method="text"/>

	<xsl:template match="//md:EntityDescriptor[md:IDPSSODescriptor]">
		<xsl:value-of select="@entityID"/>
		<xsl:text>&#x0a;</xsl:text>
	</xsl:template>
	
	<xsl:template match="text()">
		<!-- do nothing -->
	</xsl:template>
</xsl:stylesheet>
