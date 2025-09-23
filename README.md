# Voice System - Local TTS & STT

A streamlined, production-ready solution for local voice processing using **Kokoro TTS** and **Whisper STT**. This repository provides a single management script that handles installation, configuration, and operation of both services with enterprise-grade process management.

## 🎯 Why This Repository Exists

**Problem**: Setting up local voice services (TTS/STT) is complex, involving multiple components, manual configuration, and fragile process management.

**Solution**: This repository provides:
- **Single script management** - One `voice.sh` script handles everything
- **Local processing** - No cloud dependencies, complete privacy
- **Professional quality** - 67 Kokoro voices + Whisper STT accuracy
- **Enterprise reliability** - Robust process management based on production patterns
- **Minimal setup** - Just 4 files, works out of the box

## 🎙️ What voice.sh Does

The `voice.sh` script is an all-in-one management tool that:

### Core Functions:
- **🚀 Installation** - Installs Python dependencies + Kokoro TTS service
- **▶️ Service Management** - Start, stop, restart both TTS and STT services
- **📊 Status Monitoring** - Real-time status with PID tracking and port verification
- **📄 Log Management** - Live log viewing with service identification
- **🧪 Testing** - Built-in test suite to validate functionality
- **🔧 Individual Control** - Manage Kokoro and Whisper independently

### Technical Features:
- **PID File Tracking** - Robust process management with PID files
- **Port-Based Killing** - Ensures clean shutdowns by killing processes on specific ports
- **Health Monitoring** - Polls service health endpoints with timeouts
- **Embedded Whisper Server** - No separate Python files needed
- **Professional Logging** - ODRAS-style `[INFO]`, `[SUCCESS]`, `[WARNING]`, `[ERROR]` messages

## 🏗️ Why We Created This

### Before:
- Multiple scripts and files to manage
- Manual process killing and cleanup
- Fragile startup/shutdown procedures
- No integrated testing
- Complex troubleshooting

### After:
- **Single script** (`voice.sh`) handles everything
- **Bulletproof process management** - Always kills all instances
- **Integrated testing** - Validate functionality with one command
- **Professional UX** - Clear status messages and progress indicators
- **Minimal footprint** - Only 4 essential files

## 🚀 Quick Start

### 1. Install Complete Voice System
```bash
./voice.sh install
```
*Installs Python dependencies + Kokoro TTS service*

### 2. Start Voice Services
```bash
./voice.sh start
```
*Starts both Kokoro TTS (port 8880) and Whisper STT (port 2022)*

### 3. Configure MCP
Add to your `~/.cursor/mcp.json`:
```json
{
  "mcpServers": {
    "voice-mode": {
      "command": "uvx",
      "args": ["voice-mode"],
      "env": {
        "OPENAI_API_KEY": "your-openai-api-key-here",
        "VOICEMODE_TTS_BASE_URLS": "http://127.0.0.1:8880/v1",
        "VOICEMODE_STT_BASE_URLS": "http://127.0.0.1:2022/v1",
        "VOICEMODE_VOICES": "af_nova,af_sarah,af_sky,am_adam,am_echo",
        "VOICEMODE_TTS_MODELS": "gpt-4o-mini-tts,tts-1-hd,tts-1",
        "VOICEMODE_PREFER_LOCAL": "true",
        "VOICEMODE_ALWAYS_TRY_LOCAL": "true",
        "VOICEMODE_AUDIO_FORMAT": "opus",
        "VOICEMODE_OPUS_BITRATE": "32000",
        "VOICEMODE_DEBUG": "true",
        "VOICEMODE_SAVE_AUDIO": "true",
        "VOICEMODE_ALLOW_EMOTIONS": "true",
        "VOICEMODE_WHISPER_MODEL": "base",
        "VOICEMODE_WHISPER_LANGUAGE": "en"
      }
    }
  }
}
```

### 4. Use Voice Conversations
- Restart Cursor to load the new configuration
- Use Ctrl+K in Cursor to start voice conversations
- Enjoy local, private voice processing!

## 📁 Project Structure

```
voice-system/
├── voice.sh              # 🎯 All-in-one management script
├── requirements.txt      # 📦 Python dependencies
├── tests/
│   └── quick_test.sh    # 🧪 Functionality test suite
├── README.md            # 📚 This documentation
└── .gitignore          # 🚫 Git ignore rules
```

**Total: 5 files** - Ultra-minimal, production-ready setup.

## 🎯 Services

- **Kokoro TTS**: http://localhost:8880 (67 voices, local processing)
- **Whisper STT**: http://localhost:2022 (local speech recognition)
- **Kokoro Web UI**: http://localhost:8880/web/ (test TTS voices)

## 🔧 Command Reference

### Essential Commands
```bash
# Install everything
./voice.sh install

# Start services
./voice.sh start

# Check status
./voice.sh status

# Stop services
./voice.sh stop

# Restart services
./voice.sh restart

# View live logs (Ctrl+C to exit)
./voice.sh logs

# Run tests
./voice.sh test

# Get help
./voice.sh help
```

### Individual Service Management
```bash
# Kokoro TTS only
./voice.sh kokoro start
./voice.sh kokoro stop
./voice.sh kokoro status
./voice.sh kokoro logs

# Whisper STT only
./voice.sh whisper start
./voice.sh whisper stop
./voice.sh whisper status
./voice.sh whisper logs
```

## ✨ Features

- ✅ **67 Kokoro voices** (local TTS with emotional capabilities)
- ✅ **Whisper STT** (local speech recognition)
- ✅ **Single script management** (no complex setup)
- ✅ **PID file tracking** (robust process management)
- ✅ **Port-based killing** (ensures clean shutdowns)
- ✅ **Health monitoring** (real-time service status)
- ✅ **Live logs** (tail -f with service identification)
- ✅ **Integrated testing** (validate functionality)
- ✅ **Professional UX** (clear status messages)
- ✅ **Complete privacy** (no cloud dependencies)

## 🔧 Troubleshooting

### Common Issues

#### Services Won't Start
```bash
# Check what's using the ports
lsof -i :8880  # Kokoro TTS
lsof -i :2022  # Whisper STT

# Force clean restart
./voice.sh stop
./voice.sh start
```

#### Services Won't Stop
```bash
# The script uses comprehensive killing:
# 1. Kills by PID file
# 2. Kills all processes on ports 8880/2022
# 3. Kills by process name patterns
# This should always work, but if not:

# Manual cleanup
pkill -9 -f "uvicorn.*8880"
pkill -9 -f "whisper_server"
```

#### Installation Issues
```bash
# Check prerequisites
python --version  # Need Python 3.8+
pip --version     # Need pip
uvx --version     # Need uv/uvx

# Install missing prerequisites
curl -LsSf https://astral.sh/uv/install.sh | sh  # Install uv
```

#### Voice-mode Connection Issues
```bash
# Restart MCP client (Cursor) after configuration changes
# Check voice-mode status
uvx voice-mode voice-status

# Check if services are reachable
curl http://127.0.0.1:8880/health  # Kokoro
curl http://127.0.0.1:2022/health  # Whisper
```

### Debug Information

#### Check Service Status
```bash
./voice.sh status    # Detailed status with PIDs and ports
./voice.sh test      # Run full functionality test
```

#### View Logs
```bash
./voice.sh logs              # Live logs from both services
./voice.sh kokoro logs       # Kokoro TTS logs only
./voice.sh whisper logs      # Whisper STT logs only

# Manual log viewing
tail -f /tmp/kokoro.log
tail -f /tmp/whisper.log
```

#### Process Information
```bash
# Check what's running
ps aux | grep -E "(kokoro|whisper|uvicorn)"

# Check port usage
lsof -i :8880  # Kokoro TTS
lsof -i :2022  # Whisper STT
```

### Performance Tips

#### Kokoro TTS
- Uses GPU acceleration if available (CUDA)
- 67 voice packs loaded on startup (~10-15 seconds)
- Web UI available for voice testing: http://localhost:8880/web/

#### Whisper STT
- Uses 'base' model (good balance of speed/accuracy)
- Loads in ~3-5 seconds
- Supports multiple audio formats

#### System Resources
- **Kokoro**: ~2GB RAM, GPU recommended
- **Whisper**: ~1GB RAM, CPU sufficient
- **Total startup time**: ~15-20 seconds

## 🔍 Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Cursor IDE    │    │  Voice-Mode     │    │  voice.sh       │
│                 │◄──►│  MCP Server     │◄──►│  Management     │
│  (Ctrl+K for    │    │                 │    │  Script         │
│   voice chat)   │    │  Orchestrates   │    │                 │
└─────────────────┘    │  voice flow     │    │  Manages:       │
                       └─────────────────┘    │  ├─ Kokoro TTS  │
                                              │  └─ Whisper STT │
                                              └─────────────────┘
                                                       │
                                    ┌──────────────────┼──────────────────┐
                                    ▼                  ▼                  ▼
                            ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
                            │ Kokoro TTS  │    │ Whisper STT │    │   Logs &    │
                            │ Port: 8880  │    │ Port: 2022  │    │   Status    │
                            │ 67 voices   │    │ Local STT   │    │  Monitoring │
                            └─────────────┘    └─────────────┘    └─────────────┘
```

## 📋 Requirements

- **Python 3.8+** with pip
- **uv/uvx** for voice-mode installation
- **curl** for health checks
- **lsof** for port management
- **Linux/macOS/WSL** (tested on WSL2)

## 🤝 Contributing

This is a minimal, focused repository. The `voice.sh` script follows ODRAS best practices for:
- Process management
- Error handling
- User experience
- Testing integration

## 📄 License

This project is designed for local voice processing setup and management.

---

**🎙️ Ready to use local voice processing with professional-grade management!**
