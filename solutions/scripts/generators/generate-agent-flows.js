#!/usr/bin/env node
/**
 * generate-agent-flows.js — Auto-generate Copilot Agent tool-flow skeletons
 *   from solutions/config/agent-tools/tools.json.
 *
 * Reference: docs/COPILOT_AGENT.md § 5 (Tool Catalog F35–F46) + § 6 (Multi-Step Orchestration).
 *
 * Usage:
 *   node solutions/scripts/generators/generate-agent-flows.js
 *   node solutions/scripts/generators/generate-agent-flows.js --force
 *
 * Output:
 *   solutions/src/Workflows/F35_AgentCreateVisit.json .. F46_AgentLogAction.json
 *
 * Design:
 *   Each generated flow shares a consistent skeleton:
 *     Trigger (HTTP Request with tool-specific input schema)
 *       │
 *       ▼
 *     Validate_Input        (Compose — TODO business rule validation)
 *       │
 *       ▼
 *     Guardrail_Check       (Compose — TODO capability + approval evaluation)
 *       │
 *       ▼
 *     Execute_Main_Action   (Compose — placeholder; real Dataverse/Office 365 calls
 *                            to be filled by implementation sprint)
 *       │
 *       ▼
 *     Log_Action_F46        (HTTP call to F46 AgentLogAction; skipped for F46 itself)
 *       │
 *       ▼
 *     Respond_Success / Respond_Failure  (HTTP response with common schema)
 *
 *   The intent of this generator is to lock in trigger/response contracts + step naming
 *   so that implementation PRs only fill in the Execute_Main_Action body without
 *   re-authoring the plumbing.
 */

const fs = require('fs');
const path = require('path');

const argv = parseArgs(process.argv.slice(2));
const CONFIG_FILE = argv.config
    || path.join(__dirname, '..', '..', 'config', 'agent-tools', 'tools.json');
const OUTPUT_DIR = argv.output
    || path.join(__dirname, '..', '..', 'src', 'Workflows');
const FORCE = argv.force || false;

function parseArgs(args) {
    const out = {};
    for (let i = 0; i < args.length; i++) {
        const a = args[i];
        if (a === '--config' || a === '-c') out.config = args[++i];
        else if (a === '--output' || a === '-o') out.output = args[++i];
        else if (a === '--force' || a === '-f') out.force = true;
        else if (a === '--help' || a === '-h') { help(); process.exit(0); }
    }
    return out;
}

function help() {
    console.log(`
generate-agent-flows.js — Generate Copilot Agent tool-flow JSON skeletons.

Usage:
  node generate-agent-flows.js [options]

Options:
  --config, -c <path>    Path to tools.json (default: ../../config/agent-tools/tools.json)
  --output, -o <path>    Output directory (default: ../../src/Workflows)
  --force, -f            Overwrite existing flow files
  --help, -h             Show this help
    `);
}

function buildFlow(tool, commonConnRefs, commonResponseSchema) {
    const isF46 = tool.name === 'AgentLogAction';

    const actions = {
        Validate_Input: {
            type: 'Compose',
            description: `TODO: Validate trigger params against JSON schema. See docs/COPILOT_AGENT.md § 7 (Guardrails).`,
            inputs: '@triggerBody()'
        },
        Guardrail_Check: {
            type: 'Compose',
            description: `TODO: Enforce capability matrix + approval loop. requiresApproval="${tool.requiresApproval}", approvalRule="${tool.approvalRule || 'n/a'}". See COPILOT_AGENT.md § 7-§ 8.`,
            inputs: {
                toolName: tool.name,
                toolCategory: tool.category,
                requiresApproval: tool.requiresApproval,
                approvalRule: tool.approvalRule || null,
                destructive: !!tool.destructive
            },
            runAfter: { Validate_Input: ['Succeeded'] }
        },
        Execute_Main_Action: {
            type: 'Compose',
            description: `TODO: Implement main business logic for ${tool.name}. Reference: docs/COPILOT_AGENT.md § 5.`,
            inputs: {
                placeholder: `TODO implement ${tool.name}`,
                receivedParams: '@triggerBody()'
            },
            runAfter: { Guardrail_Check: ['Succeeded'] }
        }
    };

    if (!isF46) {
        actions.Log_Action_F46 = {
            type: 'Compose',
            description: 'TODO: Invoke F46 AgentLogAction (HTTP) with resolved endpoint. Non-blocking best-effort. See COPILOT_AGENT.md § 10 (visman_agent_action_log).',
            inputs: {
                sessionId: "@triggerBody()?['sessionId']",
                turnId: "@coalesce(triggerBody()?['turnId'], '')",
                planId: "@coalesce(triggerBody()?['planId'], '')",
                toolName: `${tool.id}_${tool.name}`,
                toolCategory: tool.category,
                inputParams: '@triggerBody()',
                outputResult: "@outputs('Execute_Main_Action')",
                status: 'Success',
                durationMs: 0,
                correlationId: "@triggerBody()?['correlationId']"
            },
            runAfter: { Execute_Main_Action: ['Succeeded', 'Failed'] }
        };
    }

    const successRunAfter = isF46
        ? { Execute_Main_Action: ['Succeeded'] }
        : { Log_Action_F46: ['Succeeded'] };

    const failureRunAfter = isF46
        ? { Execute_Main_Action: ['Failed', 'TimedOut'] }
        : { Execute_Main_Action: ['Failed', 'TimedOut'] };

    actions.Respond_Success = {
        type: 'Response',
        kind: 'Http',
        inputs: {
            statusCode: 200,
            schema: commonResponseSchema,
            body: {
                status: 'success',
                data: "@outputs('Execute_Main_Action')",
                errors: [],
                correlation_id: "@triggerBody()?['correlationId']"
            }
        },
        runAfter: successRunAfter
    };

    actions.Respond_Failure = {
        type: 'Response',
        kind: 'Http',
        inputs: {
            statusCode: 500,
            schema: commonResponseSchema,
            body: {
                status: 'error',
                data: {},
                errors: [`Tool ${tool.name} failed. See correlation_id for trace.`],
                correlation_id: "@triggerBody()?['correlationId']"
            }
        },
        runAfter: failureRunAfter
    };

    return {
        properties: {
            $doc: `Generated skeleton for ${tool.id} ${tool.name}. Source: solutions/config/agent-tools/tools.json. Blueprint: docs/COPILOT_AGENT.md § 5. DO NOT hand-edit; edit config + regenerate.`,
            connectionReferences: commonConnRefs,
            definition: {
                $schema: 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#',
                contentVersion: '1.0.0.0',
                parameters: {
                    $connections: { defaultValue: {}, type: 'Object' },
                    $authentication: { defaultValue: {}, type: 'SecureObject' }
                },
                triggers: {
                    Agent_Tool_Called: {
                        type: 'Request',
                        kind: 'Http',
                        description: tool.description,
                        inputs: {
                            schema: tool.triggerSchema
                        }
                    }
                },
                actions: actions
            }
        }
    };
}

function main() {
    console.log('===================================================');
    console.log('VisMan Copilot Agent Flow Generator');
    console.log('===================================================');
    console.log(`Config:  ${CONFIG_FILE}`);
    console.log(`Output:  ${OUTPUT_DIR}`);
    console.log(`Force:   ${FORCE}`);
    console.log('');

    if (!fs.existsSync(CONFIG_FILE)) {
        console.error(`❌ Config file not found: ${CONFIG_FILE}`);
        process.exit(1);
    }

    const config = JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8'));
    const tools = config.tools || [];
    if (!fs.existsSync(OUTPUT_DIR)) {
        fs.mkdirSync(OUTPUT_DIR, { recursive: true });
    }

    console.log(`Found ${tools.length} tool(s) in config.\n`);

    let created = 0, updated = 0, skipped = 0;
    for (const tool of tools) {
        const filename = `${tool.id}_${tool.name}.json`;
        const outPath = path.join(OUTPUT_DIR, filename);

        const exists = fs.existsSync(outPath);
        if (exists && !FORCE) {
            console.log(`  ⏭  ${filename} (exists, use --force to overwrite)`);
            skipped++;
            continue;
        }

        const flow = buildFlow(tool, config.commonConnectionReferences, config.commonResponseSchema);
        const json = JSON.stringify(flow, null, 2) + '\n';
        fs.writeFileSync(outPath, json);

        if (exists) {
            console.log(`  🔄 ${filename} (updated)`);
            updated++;
        } else {
            console.log(`  ✅ ${filename}`);
            created++;
        }
    }

    console.log('');
    console.log('===================================================');
    console.log(`Summary: ${created} created, ${updated} updated, ${skipped} skipped`);
    console.log('===================================================');
    console.log('');
    console.log('Next steps:');
    console.log('  1. Review generated JSON in solutions/src/Workflows/');
    console.log('  2. Run validation: bash solutions/scripts/validate.sh');
    console.log('  3. Fill in Execute_Main_Action bodies (implementation sprint).');
    console.log('');
}

main();
