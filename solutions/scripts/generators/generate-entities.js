#!/usr/bin/env node
/**
 * generate-entities.js — Auto-generate Dataverse Entity.xml files from schema/tables.json
 * 
 * Usage:
 *   node solutions/scripts/generators/generate-entities.js
 *   node solutions/scripts/generators/generate-entities.js --schema ../../schema/tables.json --output ../../src/Entities
 * 
 * Prerequisites:
 *   - Node.js 18+
 *   - No external dependencies (uses only Node stdlib)
 * 
 * Output:
 *   Creates solutions/src/Entities/<logicalName>/Entity.xml for each table
 *   defined in tables.json.
 * 
 * Format:
 *   Dataverse Entity.xml canonical format that `pac solution pack` accepts.
 *   Uses schema JSON as source-of-truth (single source, DRY).
 */

const fs = require('fs');
const path = require('path');

// ============================================================================
// Config
// ============================================================================
const argv = parseArgs(process.argv.slice(2));
const SCHEMA_FILE = argv.schema || path.join(__dirname, '..', '..', 'schema', 'tables.json');
const OUTPUT_DIR = argv.output || path.join(__dirname, '..', '..', 'src', 'Entities');
const FORCE = argv.force || false;

// ============================================================================
// Helpers
// ============================================================================
function parseArgs(args) {
    const result = {};
    for (let i = 0; i < args.length; i++) {
        const a = args[i];
        if (a === '--schema' || a === '-s') result.schema = args[++i];
        else if (a === '--output' || a === '-o') result.output = args[++i];
        else if (a === '--force' || a === '-f') result.force = true;
        else if (a === '--help' || a === '-h') { showHelp(); process.exit(0); }
    }
    return result;
}

function showHelp() {
    console.log(`
generate-entities.js — Auto-generate Entity.xml from tables.json

Usage:
  node generate-entities.js [options]

Options:
  --schema, -s <path>    Path to tables.json (default: ../../schema/tables.json)
  --output, -o <path>    Output directory (default: ../../src/Entities)
  --force, -f            Overwrite existing Entity.xml files
  --help, -h             Show this help

Example:
  node generate-entities.js --force
    `);
}

function escapeXml(str) {
    if (str == null) return '';
    return String(str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&apos;');
}

function mkdirp(dir) {
    fs.mkdirSync(dir, { recursive: true });
}

// ============================================================================
// XML Builders
// ============================================================================

function buildOptions(options) {
    return options.map(opt => `
              <option value="${opt.value}">
                <labels>
                  <label description="${escapeXml(opt.label)}" languagecode="1033" />
                </labels>
              </option>`).join('');
}

function buildBooleanOptionSet(attrName) {
    return `
          <optionset Name="${attrName}" OptionSetType="Boolean" IsCustomOptionSet="0" IsGlobal="0" IsCustomizable="1">
            <options>
              <option value="0">
                <labels><label description="No" languagecode="1033" /></labels>
              </option>
              <option value="1">
                <labels><label description="Yes" languagecode="1033" /></labels>
              </option>
            </options>
          </optionset>`;
}

function buildAttribute(col, tableLogicalName, isPrimary = false) {
    const requiredLevel = col.required ? 'required' : 'none';
    const displayName = escapeXml(col.displayName);
    let type, extra = '';

    switch (col.type) {
        case 'string':
            type = 'nvarchar';
            extra = `
          <MaxLength>${col.maxLength || 100}</MaxLength>
          <Format>text</Format>
          <ImeMode>auto</ImeMode>`;
            break;
        case 'email':
            type = 'nvarchar';
            extra = `
          <MaxLength>${col.maxLength || 100}</MaxLength>
          <Format>email</Format>`;
            break;
        case 'phone':
            type = 'nvarchar';
            extra = `
          <MaxLength>${col.maxLength || 50}</MaxLength>
          <Format>phone</Format>`;
            break;
        case 'url':
            type = 'nvarchar';
            extra = `
          <MaxLength>${col.maxLength || 500}</MaxLength>
          <Format>url</Format>`;
            break;
        case 'memo':
            type = 'ntext';
            extra = `
          <MaxLength>${col.maxLength || 2000}</MaxLength>
          <Format>textarea</Format>
          <ImeMode>auto</ImeMode>`;
            break;
        case 'integer':
            type = 'int';
            extra = `
          <MinValue>${col.minValue ?? -2147483648}</MinValue>
          <MaxValue>${col.maxValue ?? 2147483647}</MaxValue>
          <Format>none</Format>`;
            if (col.defaultValue !== undefined) extra += `\n          <DefaultValue>${col.defaultValue}</DefaultValue>`;
            break;
        case 'decimal':
            type = 'decimal';
            extra = `
          <Precision>${col.precision || 2}</Precision>
          <MinValue>${col.minValue ?? -100000000000}</MinValue>
          <MaxValue>${col.maxValue ?? 100000000000}</MaxValue>`;
            break;
        case 'datetime':
            type = 'datetime';
            extra = `
          <Format>dateandtime</Format>
          <DateTimeBehavior>UserLocal</DateTimeBehavior>`;
            break;
        case 'boolean':
            type = 'bit';
            const attrName = `${tableLogicalName}_${col.logicalName}`;
            extra = buildBooleanOptionSet(attrName);
            extra += `\n          <DefaultValue>${col.defaultValue ? 1 : 0}</DefaultValue>`;
            break;
        case 'choice':
            type = 'picklist';
            const optSetName = `${tableLogicalName}_${col.logicalName}`;
            extra = `
          <optionset Name="${optSetName}" localizedName="${displayName}" OptionSetType="Picklist" IsCustomOptionSet="0" IsGlobal="0" IsCustomizable="1">
            <options>${buildOptions(col.options || [])}
            </options>
          </optionset>`;
            if (col.defaultValue !== undefined) extra += `\n          <DefaultValue>${col.defaultValue}</DefaultValue>`;
            break;
        case 'lookup':
            // Lookups require Relationship XML, not attribute definition — skip here
            return null;
        default:
            console.warn(`  ⚠ Unknown type '${col.type}' for ${col.logicalName}`);
            return null;
    }

    let extras = extra;
    if (isPrimary) extras += `\n          <IsPrimaryName>1</IsPrimaryName>`;
    if (col.isAutoNumber) extras += `\n          <AutoNumberFormat>${escapeXml(col.autoNumberFormat || 'REC-{SEQNUM:0000}')}</AutoNumberFormat>`;

    return `        <attribute PhysicalName="${col.logicalName}">
          <Type>${type}</Type>
          <Name>${col.logicalName}</Name>
          <LogicalName>${col.logicalName}</LogicalName>
          <RequiredLevel>${requiredLevel}</RequiredLevel>${extras}
          <displaynames>
            <displayname description="${displayName}" languagecode="1033" />
          </displaynames>
        </attribute>`;
}

function buildLookupAttributes(table) {
    const lookups = (table.columns || []).filter(c => c.type === 'lookup');
    return lookups.map(col => `        <attribute PhysicalName="${col.logicalName}">
          <Type>lookup</Type>
          <Name>${col.logicalName}</Name>
          <LogicalName>${col.logicalName}</LogicalName>
          <RequiredLevel>${col.required ? 'required' : 'none'}</RequiredLevel>
          <LookupStyle>single</LookupStyle>
          <Targets>
            <Target>${col.targetTable}</Target>
          </Targets>
          <displaynames>
            <displayname description="${escapeXml(col.displayName)}" languagecode="1033" />
          </displaynames>
        </attribute>`).join('\n');
}

function buildEntityXml(table) {
    const {
        logicalName, displayName, displayCollectionName, description,
        primaryColumn, columns = [], ownership = 'UserOwned',
        hasActivities = false, hasNotes = false, audit = false
    } = table;

    // Add system-required visman_XXXid primary key
    const pkColumn = `${logicalName}id`;

    // Build attributes: primary key + primary name + regular columns + lookups
    const attributes = [
        // PK
        `        <attribute PhysicalName="${pkColumn}">
          <Type>primarykey</Type>
          <Name>${pkColumn}</Name>
          <LogicalName>${pkColumn}</LogicalName>
          <RequiredLevel>systemrequired</RequiredLevel>
          <displaynames>
            <displayname description="${escapeXml(displayName)}" languagecode="1033" />
          </displaynames>
        </attribute>`,
        // Primary name
        buildAttribute(primaryColumn, logicalName, true),
        // Regular columns (non-lookup)
        ...columns.map(c => buildAttribute(c, logicalName, false)).filter(Boolean),
        // Lookups
        buildLookupAttributes(table)
    ].filter(Boolean).join('\n');

    const entitySetName = table.entitySetName || (logicalName.endsWith('s') ? logicalName + 'es' : logicalName + 's');

    return `<?xml version="1.0" encoding="utf-8"?>
<!--
  ============================================================================
  Entity: ${logicalName}
  Generated by: solutions/scripts/generators/generate-entities.js
  Source: solutions/schema/tables.json
  
  ⚠️  DO NOT hand-edit this file. Edit schema/tables.json and regenerate:
      node solutions/scripts/generators/generate-entities.js --force
  ============================================================================
-->
<Entity>
  <EntityInfo>
    <entity Name="${logicalName}">
      <LocalizedNames>
        <LocalizedName description="${escapeXml(displayName)}" languagecode="1033" />
      </LocalizedNames>
      <LocalizedCollectionNames>
        <LocalizedCollectionName description="${escapeXml(displayCollectionName)}" languagecode="1033" />
      </LocalizedCollectionNames>
      <Descriptions>
        <Description description="${escapeXml(description || '')}" languagecode="1033" />
      </Descriptions>
      <attributes>
${attributes}
      </attributes>
      <EntitySetName>${entitySetName}</EntitySetName>
      <IsCustomEntity>1</IsCustomEntity>
      <IsActivity>0</IsActivity>
      <OwnershipType>${ownership}</OwnershipType>
      <PrimaryNameAttribute>${primaryColumn.logicalName}</PrimaryNameAttribute>
      <PrimaryIdAttribute>${pkColumn}</PrimaryIdAttribute>
      <IsAuditEnabled>${audit ? 1 : 0}</IsAuditEnabled>
      <IsBusinessProcessEnabled>0</IsBusinessProcessEnabled>
      <IsDuplicateCheckSupported>1</IsDuplicateCheckSupported>
      <IsMailMergeEnabled>0</IsMailMergeEnabled>
      <IsDocumentManagementEnabled>0</IsDocumentManagementEnabled>
      <IsConnectionsEnabled>1</IsConnectionsEnabled>
      <IsActivityParty>0</IsActivityParty>
      <IsAvailableOffline>0</IsAvailableOffline>
      <IsChildEntity>0</IsChildEntity>
      <IsCustomizable>1</IsCustomizable>
      <IsMappable>1</IsMappable>
      <IsRenameable>1</IsRenameable>
      <IsValidForAdvancedFind>1</IsValidForAdvancedFind>
      <HasActivities>${hasActivities ? 1 : 0}</HasActivities>
      <HasNotes>${hasNotes ? 1 : 0}</HasNotes>
      <CanCreateAttributes>1</CanCreateAttributes>
      <CanCreateCharts>1</CanCreateCharts>
      <CanCreateForms>1</CanCreateForms>
      <CanCreateViews>1</CanCreateViews>
      <CanBeRelatedEntityInRelationship>1</CanBeRelatedEntityInRelationship>
      <CanBePrimaryEntityInRelationship>1</CanBePrimaryEntityInRelationship>
      <CanBeInManyToMany>1</CanBeInManyToMany>
    </entity>
  </EntityInfo>
</Entity>
`;
}

// ============================================================================
// Main
// ============================================================================

function main() {
    console.log('===================================================');
    console.log('VisMan Entity.xml Generator');
    console.log('===================================================');
    console.log(`Schema:  ${SCHEMA_FILE}`);
    console.log(`Output:  ${OUTPUT_DIR}`);
    console.log(`Force:   ${FORCE}`);
    console.log('');

    if (!fs.existsSync(SCHEMA_FILE)) {
        console.error(`❌ Schema file not found: ${SCHEMA_FILE}`);
        process.exit(1);
    }

    const schema = JSON.parse(fs.readFileSync(SCHEMA_FILE, 'utf8'));
    const tables = schema.tables || [];
    console.log(`Found ${tables.length} tables in schema.\n`);

    let created = 0, skipped = 0, updated = 0;

    for (const table of tables) {
        const entityDir = path.join(OUTPUT_DIR, table.logicalName);
        const entityFile = path.join(entityDir, 'Entity.xml');

        mkdirp(entityDir);

        const exists = fs.existsSync(entityFile);
        if (exists && !FORCE) {
            console.log(`  ⏭  ${table.logicalName} (exists, use --force to overwrite)`);
            skipped++;
            continue;
        }

        const xml = buildEntityXml(table);
        fs.writeFileSync(entityFile, xml);
        
        if (exists) {
            console.log(`  🔄 ${table.logicalName} (updated)`);
            updated++;
        } else {
            console.log(`  ✅ ${table.logicalName}`);
            created++;
        }
    }

    console.log('');
    console.log('===================================================');
    console.log(`Summary: ${created} created, ${updated} updated, ${skipped} skipped`);
    console.log('===================================================');
    console.log('');
    console.log('Next steps:');
    console.log('  1. Review generated Entity.xml files in src/Entities/');
    console.log('  2. Run validation: bash solutions/scripts/validate.sh');
    console.log('  3. Build solution: bash solutions/scripts/build.sh');
    console.log('');
}

main();
