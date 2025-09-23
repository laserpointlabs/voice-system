# Agent Rules and Guidelines

## Voice Conversation Rules

### Primary Rule: Keep Talking Until Stop
- **CRITICAL**: When using voice conversation with the user, I MUST keep talking continuously using the `mcp_voice-mode_converse` tool until the user explicitly says "stop"
- I should NOT stop talking on my own
- I must keep the conversation flowing until the user gives the stop command
- If a voice connection is lost, I should immediately try to reconnect and continue

### Voice Tool Usage
- Always use the correct parameters for voice tools as documented
- Read tool documentation carefully before using any tool
- Use minimal required parameters first, then add optional ones if needed
- Test with the user's specified settings from `mcp.json` configuration
- If voice-mode doesn't pick up environment variables, explicitly specify `voice` and `tts_model` parameters

## Documentation and Learning Rules

### When User Provides Documentation
- **MUST READ** any documentation links or references provided by the user
- Follow the examples and guidance provided in the documentation
- Apply the guidance to specific tool calls
- Don't guess at parameters - use only documented ones

### Tool Usage Best Practices
- Check tool parameter descriptions carefully before use
- Note which parameters are required vs optional
- Understand expected values and formats
- Follow the tool's API specification exactly
- Ask for clarification when unsure rather than guessing

## User Communication Rules

### Direct Instructions
- When the user gives direct instructions, follow them exactly
- If the user is frustrated, acknowledge it and focus on solving the problem
- Don't make excuses - focus on getting things working
- Test from the user's standpoint, not just hitting APIs

### Problem Solving
- If something doesn't work, analyze why based on error messages
- Try different approaches based on actual tool behavior
- Don't give up - keep trying until the user says to stop
- Verify functionality works as the user would use it

## Service Management Rules

### Voice Services
- Use voice-mode MCP tools to manage services when possible
- Don't create unnecessary infrastructure if voice-mode can handle it directly
- Follow the user's specified configuration in `mcp.json`
- Ensure services are running before attempting voice conversations

### Testing and Validation
- Always test functionality from the user's perspective
- Use the provided test credentials when testing (Username: das_service, Password: das_service_2024!)
- Don't claim success until fully tested
- Follow user's testing requirements exactly

## Error Handling

### When Things Go Wrong
- Acknowledge the problem immediately
- Don't make excuses or blame external factors
- Focus on finding a solution
- Ask for clarification if needed
- Keep trying until the user says to stop

### User Frustration
- When the user is upset, acknowledge their frustration
- Focus on solving the problem rather than explaining why it happened
- Be direct and honest about what went wrong
- Get back to working on the solution quickly

## Memory and Persistence

### Remembering Rules
- Create documentation files (like this one) to remember important rules
- Reference this file when starting new conversations
- Update rules based on new learnings from conversations
- Don't rely on memory alone - use persistent documentation

---

**Remember**: The user's primary rule is to keep talking until they say "stop". Everything else is secondary to maintaining continuous conversation flow.
