/// Optional Groq API key for remote AI requests.
///
/// Leave empty in source control. Supply a real value locally (never commit it)
/// only if you extend the built-in offline AI Copilot with remote requests.
const String groqApiKey = String.fromEnvironment('GROQ_API_KEY');
