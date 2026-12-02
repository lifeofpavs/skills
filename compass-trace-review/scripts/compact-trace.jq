# Reduce one PostHog TraceQuery response to the fields a reviewer needs.
# - Only "rag-chat" generations count; "chat-history-summary" calls are skipped.
# - PostHog truncates long inputs on later steps, so the conversation comes from the
#   first step and tool results are collected from every step (deduplicated).
# - The system prompt is dropped: read it from lib/prompts/chat-system.ts.
def text_of: if type == "string" then . else (map(select(.type == "text") | .text) | join("\n")) end;

.results[0] as $t
| (($t.events // [])
    | map(select(.event == "$ai_generation" and .properties["$ai_span_name"] == "rag-chat"))
    | sort_by(.createdAt) | map(.properties)) as $steps
# Skip traces with no chat step yet (still ingesting, or only a history summary).
| select($steps | length > 0)
| {
    trace_id: $t.id,
    session_id: $t.aiSessionId,
    created_at: $t.createdAt,
    language: $steps[0].language,
    latency_s: $t.totalLatency,
    cost_usd: $t.totalCost,
    error_count: $t.errorCount,
    stop_reasons: [$steps[]["$ai_stop_reason"]],
    conversation: [($steps[0]["$ai_input"] // [])[] | select(.role == "user" or .role == "assistant")
      | {role, text: (.content | text_of)} | select(.text != "")],
    tool_calls: [$steps[]["$ai_output_choices"][]?.content
      | arrays | .[] | select(.type == "tool-call")
      | {name: .function.name, args: .function.arguments}],
    tool_results: ([$steps[] | (.["$ai_input"] // [])[] | select(.role == "tool") | .content[]]
      | unique_by(.toolCallId) | map({tool: .toolName, output: .output.value})),
    answer: (($steps[-1]["$ai_output_choices"] // []) | map(.content | text_of) | join("\n"))
  }
