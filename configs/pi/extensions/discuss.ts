import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  let enabled = false;
  let previousTools: string[] = [];

  const readOnlyTools = ["read", "grep", "find", "ls"];

  pi.registerCommand("discuss", {
    description: "Toggle read-only discussion mode",

    handler: async (_args, ctx) => {
      if (!ctx.isIdle()) {
        ctx.ui.notify("Wait for the agent to finish.", "warning");
        return;
      }

      enabled = !enabled;

      if (enabled) {
        previousTools = pi.getActiveTools();

        pi.setActiveTools(
          pi.getAllTools()
            .map(t => t.name)
            .filter(name => readOnlyTools.includes(name))
        );
      } else {
        pi.setActiveTools(previousTools);
      }

      ctx.ui.setStatus(
        "discuss",
        enabled ? "DISCUSS" : undefined
      );

      ctx.ui.notify(
        enabled ? "Discussion mode enabled" : "Normal mode restored",
        "info"
      );
    }
  });

  pi.on("tool_call", async (event) => {
    if (enabled && !readOnlyTools.includes(event.toolName)) {
      return {
        block: true,
        reason: "Discussion mode is read-only."
      };
    }
  });

  pi.on("before_agent_start", async (event) => {
    if (!enabled) return;

    return {
      systemPrompt: event.systemPrompt + `

CURRENT MODE: DISCUSSION (READ-ONLY)
- This mode takes precedence over requests to implement changes.
- If the user requests a modification, explain why it cannot
  be performed in discussion mode.
- Do not attempt alternative methods to bypass restrictions.
- Previously available tools may no longer be available.
- Missing write or execution tools are intentional.
- Stop investigating an action once it is identified as prohibited.
- Implementation requires discussion mode to be disabled.
`
    };
  });
}
