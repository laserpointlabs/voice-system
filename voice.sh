#!/bin/bash
# Voice Services Management Script
# Single script to manage Kokoro TTS and Whisper STT services
# Based on ODRAS best practices

set -e

# Whisper STT Server Code (embedded)
WHISPER_SERVER_CODE='#!/usr/bin/env python3
"""
Simple Whisper STT Server
Provides OpenAI-compatible API for speech-to-text
"""

import whisper
import uvicorn
from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.responses import JSONResponse
import tempfile
import os
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Whisper STT Server", version="1.0.0")

# Load Whisper model
model = None

@app.on_event("startup")
async def startup_event():
    global model
    logger.info("Loading Whisper model...")
    model = whisper.load_model("base")
    logger.info("Whisper model loaded successfully!")

@app.get("/health")
async def health_check():
    return {"status": "healthy", "model": "whisper-base"}

@app.post("/v1/audio/transcriptions")
async def transcribe_audio(file: UploadFile = File(...)):
    try:
        # Save uploaded file temporarily
        with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp_file:
            content = await file.read()
            tmp_file.write(content)
            tmp_file_path = tmp_file.name

        # Transcribe using Whisper
        result = model.transcribe(tmp_file_path, language="en")

        # Clean up temp file
        os.unlink(tmp_file_path)

        return JSONResponse({
            "text": result["text"].strip()
        })

    except Exception as e:
        logger.error(f"Transcription error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/v1/models")
async def list_models():
    return {
        "object": "list",
        "data": [
            {
                "id": "whisper-1",
                "object": "model",
                "created": 1677610602,
                "owned_by": "openai"
            }
        ]
    }

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=2022)
'

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
GRAY='\033[0;90m'
NC='\033[0m' # No Color

# Configuration
KOKORO_PORT=8880
WHISPER_PORT=2022
KOKORO_URL="http://127.0.0.1:$KOKORO_PORT"
WHISPER_URL="http://127.0.0.1:$WHISPER_PORT"

# Files
KOKORO_LOG="/tmp/kokoro.log"
WHISPER_LOG="/tmp/whisper.log"
WHISPER_TEMP_FILE="/tmp/whisper_server.py"
KOKORO_PID_FILE="/tmp/kokoro.pid"
WHISPER_PID_FILE="/tmp/whisper.pid"

# Helper functions (ODRAS-style)
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Kokoro is running (ODRAS-style)
is_kokoro_running() {
    if [[ -f "$KOKORO_PID_FILE" ]]; then
        local pid=$(cat "$KOKORO_PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            return 0
        else
            rm -f "$KOKORO_PID_FILE"
        fi
    fi

    # Check if any process is using our port
    if lsof -Pi :$KOKORO_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    fi

    return 1
}

# Check if Whisper is running (ODRAS-style)
is_whisper_running() {
    if [[ -f "$WHISPER_PID_FILE" ]]; then
        local pid=$(cat "$WHISPER_PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            return 0
        else
            rm -f "$WHISPER_PID_FILE"
        fi
    fi

    # Check if any process is using our port
    if lsof -Pi :$WHISPER_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    fi

    return 1
}

# Create Whisper server file
create_whisper_server() {
    echo "$WHISPER_SERVER_CODE" > "$WHISPER_TEMP_FILE"
    chmod +x "$WHISPER_TEMP_FILE"
}

# Start Kokoro TTS (ODRAS-style)
start_kokoro() {
    print_status "Starting Kokoro TTS..."

    if is_kokoro_running; then
        if [[ -f "$KOKORO_PID_FILE" ]]; then
            local pid=$(cat "$KOKORO_PID_FILE")
            print_warning "Kokoro TTS is already running (PID: $pid)"
        else
            local port_pid=$(lsof -Pi :$KOKORO_PORT -sTCP:LISTEN -t 2>/dev/null | head -1)
            print_warning "Kokoro TTS is already running (PID: ${port_pid:-unknown}, started outside script)"
        fi
        return 0
    fi

    # Check if port is available
    if lsof -Pi :$KOKORO_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
        print_error "Port $KOKORO_PORT is already in use"
        return 1
    fi

    # Start Kokoro
    cd /home/jdehart/.voicemode/services/kokoro
    nohup ./start-gpu.sh > "$KOKORO_LOG" 2>&1 &
    local pid=$!

    # Save PID
    echo "$pid" > "$KOKORO_PID_FILE"

    # Wait and verify
    sleep 3
    if ps -p "$pid" > /dev/null 2>&1; then
        print_success "Kokoro TTS started successfully (PID: $pid)"
        print_status "Logs: tail -f $KOKORO_LOG"
        print_status "URL: $KOKORO_URL"
        return 0
    else
        print_error "Failed to start Kokoro TTS"
        rm -f "$KOKORO_PID_FILE"
        return 1
    fi
}

# Start Whisper STT (ODRAS-style)
start_whisper() {
    print_status "Starting Whisper STT..."

    if is_whisper_running; then
        if [[ -f "$WHISPER_PID_FILE" ]]; then
            local pid=$(cat "$WHISPER_PID_FILE")
            print_warning "Whisper STT is already running (PID: $pid)"
        else
            local port_pid=$(lsof -Pi :$WHISPER_PORT -sTCP:LISTEN -t 2>/dev/null | head -1)
            print_warning "Whisper STT is already running (PID: ${port_pid:-unknown}, started outside script)"
        fi
        return 0
    fi

    # Check if port is available
    if lsof -Pi :$WHISPER_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
        print_error "Port $WHISPER_PORT is already in use"
        return 1
    fi

    # Create Whisper server file
    create_whisper_server

    # Start Whisper
    cd /home/jdehart/working/voice-system
    nohup python "$WHISPER_TEMP_FILE" > "$WHISPER_LOG" 2>&1 &
    local pid=$!

    # Save PID
    echo "$pid" > "$WHISPER_PID_FILE"

    # Wait and verify
    sleep 3
    if ps -p "$pid" > /dev/null 2>&1; then
        print_success "Whisper STT started successfully (PID: $pid)"
        print_status "Logs: tail -f $WHISPER_LOG"
        print_status "URL: $WHISPER_URL"
        return 0
    else
        print_error "Failed to start Whisper STT"
        rm -f "$WHISPER_PID_FILE"
        return 1
    fi
}

# Stop Kokoro TTS (ODRAS-style)
stop_kokoro() {
    print_status "Stopping Kokoro TTS..."

    if [[ -f "$KOKORO_PID_FILE" ]]; then
        local pid=$(cat "$KOKORO_PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            kill "$pid"
            sleep 2

            # Force kill if still running
            if ps -p "$pid" > /dev/null 2>&1; then
                kill -9 "$pid" 2>/dev/null
            fi

            rm -f "$KOKORO_PID_FILE"
            print_success "Kokoro TTS stopped"
        else
            print_warning "Kokoro TTS was not running"
            rm -f "$KOKORO_PID_FILE"
        fi
    else
        print_warning "No PID file found - Kokoro may not be running"
    fi

    # Always check for and kill processes on port (ODRAS pattern)
    local port_pids=$(lsof -ti tcp:$KOKORO_PORT 2>/dev/null)
    if [[ -n "$port_pids" ]]; then
        print_status "Found processes on port $KOKORO_PORT, killing them..."
        echo "$port_pids" | xargs kill -9 2>/dev/null || true
        sleep 1

        # Verify port is free
        if lsof -ti tcp:$KOKORO_PORT >/dev/null 2>&1; then
            print_warning "Some processes may still be using port $KOKORO_PORT"
        else
            print_success "Port $KOKORO_PORT is now free"
        fi
    else
        print_status "No processes found on port $KOKORO_PORT"
    fi
}

# Stop Whisper STT (ODRAS-style)
stop_whisper() {
    print_status "Stopping Whisper STT..."

    if [[ -f "$WHISPER_PID_FILE" ]]; then
        local pid=$(cat "$WHISPER_PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            kill "$pid"
            sleep 2

            # Force kill if still running
            if ps -p "$pid" > /dev/null 2>&1; then
                kill -9 "$pid" 2>/dev/null
            fi

            rm -f "$WHISPER_PID_FILE"
            print_success "Whisper STT stopped"
        else
            print_warning "Whisper STT was not running"
            rm -f "$WHISPER_PID_FILE"
        fi
    else
        print_warning "No PID file found - Whisper may not be running"
    fi

    # Always check for and kill processes on port (ODRAS pattern)
    local port_pids=$(lsof -ti tcp:$WHISPER_PORT 2>/dev/null)
    if [[ -n "$port_pids" ]]; then
        print_status "Found processes on port $WHISPER_PORT, killing them..."
        echo "$port_pids" | xargs kill -9 2>/dev/null || true
        sleep 1

        # Verify port is free
        if lsof -ti tcp:$WHISPER_PORT >/dev/null 2>&1; then
            print_warning "Some processes may still be using port $WHISPER_PORT"
        else
            print_success "Port $WHISPER_PORT is now free"
        fi
    else
        print_status "No processes found on port $WHISPER_PORT"
    fi

    # Clean up temporary Whisper file
    if [ -f "$WHISPER_TEMP_FILE" ]; then
        rm -f "$WHISPER_TEMP_FILE"
    fi
}

# Start both services
start_all() {
    echo -e "${BLUE}🎙️  Starting Voice Services...${NC}"
    echo ""

    # Start services
    start_kokoro
    start_whisper

    # Wait for services to be ready
    echo ""
    print_status "Waiting for services to be ready..."

    local max_attempts=15
    local attempt=1

    while [ $attempt -le $max_attempts ]; do
        local kokoro_ready=false
        local whisper_ready=false

        # Check service health
        if curl -s "$KOKORO_URL/health" >/dev/null 2>&1; then
            kokoro_ready=true
        fi
        if curl -s "$WHISPER_URL/health" >/dev/null 2>&1; then
            whisper_ready=true
        fi

        if [ "$kokoro_ready" = true ] && [ "$whisper_ready" = true ]; then
            print_success "All services are ready!"
            break
        fi

        if [ $attempt -eq $max_attempts ]; then
            print_warning "Services may not be fully ready, continuing..."
            break
        fi

        echo -e "${YELLOW}⏱️  Attempt $attempt/$max_attempts - waiting for services...${NC}"
        sleep 2
        attempt=$((attempt + 1))
    done

    echo ""
    echo -e "${BLUE}🔍 Final Status:${NC}"
    if curl -s "$KOKORO_URL/health" >/dev/null 2>&1; then
        echo -e "${GREEN}✅ Kokoro TTS is running${NC}"
    else
        echo -e "${RED}❌ Kokoro TTS is not running${NC}"
    fi

    if curl -s "$WHISPER_URL/health" >/dev/null 2>&1; then
        echo -e "${GREEN}✅ Whisper STT is running${NC}"
    else
        echo -e "${RED}❌ Whisper STT is not running${NC}"
    fi

    echo ""
    print_success "Voice services startup complete!"
    echo ""
    echo -e "${BLUE}📋 Service URLs:${NC}"
    echo "  Kokoro TTS:  $KOKORO_URL"
    echo "  Web UI:      $KOKORO_URL/web/"
    echo "  Whisper STT: $WHISPER_URL"
}

# Stop both services
stop_all() {
    echo -e "${BLUE}🛑 Stopping Voice Services...${NC}"
    echo ""

    stop_kokoro
    stop_whisper

    print_success "Voice services stopped!"
}

# Restart both services (ODRAS-style)
restart_all() {
    print_status "Restarting Voice Services..."

    # First, kill any process using our ports
    print_status "Checking for processes on ports..."
    local kokoro_port_pids=$(lsof -ti tcp:$KOKORO_PORT 2>/dev/null)
    local whisper_port_pids=$(lsof -ti tcp:$WHISPER_PORT 2>/dev/null)

    if [[ -n "$kokoro_port_pids" ]]; then
        print_status "Found processes on port $KOKORO_PORT, killing them..."
        echo "$kokoro_port_pids" | xargs kill -9 2>/dev/null || true
        sleep 1

        # Verify port is free
        if lsof -ti tcp:$KOKORO_PORT >/dev/null 2>&1; then
            print_warning "Some processes may still be using port $KOKORO_PORT"
        else
            print_success "Port $KOKORO_PORT is now free"
        fi
    fi

    if [[ -n "$whisper_port_pids" ]]; then
        print_status "Found processes on port $WHISPER_PORT, killing them..."
        echo "$whisper_port_pids" | xargs kill -9 2>/dev/null || true
        sleep 1

        # Verify port is free
        if lsof -ti tcp:$WHISPER_PORT >/dev/null 2>&1; then
            print_warning "Some processes may still be using port $WHISPER_PORT"
        else
            print_success "Port $WHISPER_PORT is now free"
        fi
    fi

    # Now do the regular stop and start
    stop_all
    sleep 2
    start_all
}

# Show status
show_status() {
    echo -e "${BLUE}🔍 Voice Services Status:${NC}"
    echo ""

    # Kokoro status
    if is_kokoro_running; then
        if [[ -f "$KOKORO_PID_FILE" ]]; then
            local pid=$(cat "$KOKORO_PID_FILE")
            print_success "✓ Kokoro TTS running (PID: $pid)"
        else
            local port_pid=$(lsof -Pi :$KOKORO_PORT -sTCP:LISTEN -t 2>/dev/null | head -1)
            print_success "✓ Kokoro TTS running (PID: ${port_pid:-unknown})"
            print_warning "⚠ Started outside of voice.sh (no PID file)"
        fi
        print_status "Port: $KOKORO_PORT"
        print_status "Logs: $KOKORO_LOG"

        # Check if port is listening
        if lsof -Pi :$KOKORO_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
            print_success "✓ Port $KOKORO_PORT is listening"
        else
            print_warning "⚠ Port $KOKORO_PORT is not listening"
        fi
    else
        print_error "✗ Kokoro TTS not running"
    fi

    echo ""

    # Whisper status
    if is_whisper_running; then
        if [[ -f "$WHISPER_PID_FILE" ]]; then
            local pid=$(cat "$WHISPER_PID_FILE")
            print_success "✓ Whisper STT running (PID: $pid)"
        else
            local port_pid=$(lsof -Pi :$WHISPER_PORT -sTCP:LISTEN -t 2>/dev/null | head -1)
            print_success "✓ Whisper STT running (PID: ${port_pid:-unknown})"
            print_warning "⚠ Started outside of voice.sh (no PID file)"
        fi
        print_status "Port: $WHISPER_PORT"
        print_status "Logs: $WHISPER_LOG"

        # Check if port is listening
        if lsof -Pi :$WHISPER_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
            print_success "✓ Port $WHISPER_PORT is listening"
        else
            print_warning "⚠ Port $WHISPER_PORT is not listening"
        fi
    else
        print_error "✗ Whisper STT not running"
    fi

    echo ""
    echo -e "${BLUE}📋 Service URLs:${NC}"
    echo "  Kokoro TTS:  $KOKORO_URL"
    echo "  Web UI:      $KOKORO_URL/web/"
    echo "  Whisper STT: $WHISPER_URL"
}

# Show logs (ODRAS-style)
show_logs() {
    if [[ -f "$KOKORO_LOG" ]] || [[ -f "$WHISPER_LOG" ]]; then
        print_status "Showing live service logs (Ctrl+C to exit):"
        echo ""

        # Show logs from both files with labels
        tail -f -n 20 "$KOKORO_LOG" "$WHISPER_LOG" 2>/dev/null | while IFS= read -r line; do
            if [[ "$line" == *"==> /tmp/kokoro.log <=="* ]]; then
                echo ""
                echo -e "${GREEN}━━━ [KOKORO TTS] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
            elif [[ "$line" == *"==> /tmp/whisper.log <=="* ]]; then
                echo ""
                echo -e "${BLUE}━━━ [WHISPER STT] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
            elif [[ "$line" != "==> "* ]] && [[ -n "$line" ]]; then
                echo "$line"
            fi
        done
    else
        print_warning "No log files found"
        print_status "Start the services first with: ./voice.sh start"
    fi
}

# Install everything (dependencies + services)
install_all() {
    echo -e "${BLUE}🚀 Installing Complete Voice System...${NC}"
    echo ""

    # Check prerequisites
    if ! command -v pip &> /dev/null; then
        print_error "pip is not installed. Please install Python and pip first."
        exit 1
    fi

    if ! command -v uvx &> /dev/null; then
        print_error "uvx is not installed. Please install uv first."
        echo "   Install with: curl -LsSf https://astral.sh/uv/install.sh | sh"
        exit 1
    fi

    # Step 1: Install Python dependencies
    print_status "Step 1: Installing Python dependencies..."
    if [ ! -f "requirements.txt" ]; then
        print_error "requirements.txt not found in current directory"
        exit 1
    fi

    pip install -r requirements.txt
    if [ $? -ne 0 ]; then
        print_error "Failed to install Python dependencies"
        exit 1
    fi
    print_success "Python dependencies installed"
    echo ""

    # Step 2: Install Kokoro TTS
    print_status "Step 2: Installing Kokoro TTS..."
    uvx voice-mode kokoro install
    if [ $? -ne 0 ]; then
        print_error "Failed to install Kokoro TTS"
        exit 1
    fi
    print_success "Kokoro TTS installed"
    echo ""

    # Step 3: Whisper STT ready
    print_status "Step 3: Whisper STT ready (installed via requirements.txt)"
    print_success "Whisper STT ready"
    echo ""

    # Step 4: Show configuration
    print_status "Step 4: Voice-mode configuration..."
    print_warning "Please add the following to your ~/.cursor/mcp.json:"
    echo ""
    cat << 'EOF'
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
EOF
    echo ""

    print_success "Voice System Installation Complete!"
    echo ""
    print_status "Next steps:"
    echo "  1. Add the MCP configuration above to ~/.cursor/mcp.json"
    echo "  2. Restart Cursor to load the new configuration"
    echo "  3. Start services: ./voice.sh start"
    echo "  4. Test conversation: Use Ctrl+K in Cursor to start voice chat"
}

# Run test suite
run_tests() {
    echo -e "${BLUE}🧪 Voice Services Test Suite${NC}"
    echo ""

    # Check if test file exists
    if [[ ! -f "tests/quick_test.sh" ]]; then
        print_error "Test file not found: tests/quick_test.sh"
        exit 1
    fi

    print_status "Running voice.sh functionality test..."
    echo ""

    # Run the quick test with timeout to prevent hanging
    timeout 120 ./tests/quick_test.sh
    local test_result=$?

    # Handle timeout
    if [ $test_result -eq 124 ]; then
        print_error "❌ Test timed out after 2 minutes"
        exit 1
    fi

    echo ""
    if [ $test_result -eq 0 ]; then
        print_success "🎉 All tests passed! Voice.sh is working correctly."
        exit 0
    else
        print_error "❌ Some tests failed. Check output above for details."
        exit 1
    fi
}

# Show help
show_help() {
    echo -e "${BLUE}🎙️  Voice Services Management${NC}"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo -e "  ${GREEN}install${NC}        Install complete voice system (dependencies + services)"
    echo -e "  ${GREEN}start${NC}          Start both Kokoro TTS and Whisper STT services"
    echo -e "  ${GREEN}stop${NC}           Stop both services"
    echo -e "  ${GREEN}restart${NC}        Restart both services"
    echo -e "  ${GREEN}status${NC}         Check status of both services"
    echo -e "  ${GREEN}logs${NC}           Show live logs from both services"
    echo -e "  ${GREEN}test${NC}           Run test suite to validate functionality"
    echo -e "  ${GREEN}kokoro${NC}         Manage only Kokoro TTS service"
    echo -e "  ${GREEN}whisper${NC}        Manage only Whisper STT service"
    echo -e "  ${GREEN}help${NC}           Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 install            # Install complete voice system"
    echo "  $0 start              # Start both services"
    echo "  $0 status             # Check if services are running"
    echo "  $0 logs               # View live service logs"
    echo "  $0 test               # Run test suite"
    echo "  $0 kokoro start       # Start only Kokoro TTS"
    echo "  $0 whisper stop       # Stop only Whisper STT"
}

# Manage individual services
manage_kokoro() {
    local action=$1
    case $action in
        start)
            start_kokoro
            ;;
        stop)
            stop_kokoro
            ;;
        restart)
            stop_kokoro
            sleep 2
            start_kokoro
            ;;
        status)
            if is_kokoro_running; then
                print_success "✓ Kokoro TTS is running"
            else
                print_error "✗ Kokoro TTS is not running"
            fi
            ;;
        logs)
            if [[ -f "$KOKORO_LOG" ]]; then
                print_status "Showing live Kokoro TTS logs (Ctrl+C to exit):"
                echo -e "${GREEN}━━━ [KOKORO TTS] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
                tail -f "$KOKORO_LOG"
            else
                print_warning "No Kokoro logs found"
                print_status "Start Kokoro first with: ./voice.sh kokoro start"
            fi
            ;;
        *)
            echo "Usage: $0 kokoro {start|stop|restart|status|logs}"
            ;;
    esac
}

manage_whisper() {
    local action=$1
    case $action in
        start)
            start_whisper
            ;;
        stop)
            stop_whisper
            ;;
        restart)
            stop_whisper
            sleep 2
            start_whisper
            ;;
        status)
            if is_whisper_running; then
                print_success "✓ Whisper STT is running"
            else
                print_error "✗ Whisper STT is not running"
            fi
            ;;
        logs)
            if [[ -f "$WHISPER_LOG" ]]; then
                print_status "Showing live Whisper STT logs (Ctrl+C to exit):"
                echo -e "${BLUE}━━━ [WHISPER STT] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
                tail -f "$WHISPER_LOG"
            else
                print_warning "No Whisper logs found"
                print_status "Start Whisper first with: ./voice.sh whisper start"
            fi
            ;;
        *)
            echo "Usage: $0 whisper {start|stop|restart|status|logs}"
            ;;
    esac
}

# Main script logic
case "${1:-help}" in
    install)
        install_all
        ;;
    start)
        start_all
        ;;
    stop)
        stop_all
        ;;
    restart)
        restart_all
        ;;
    status)
        show_status
        ;;
    logs)
        show_logs
        ;;
    test)
        run_tests "$2"
        ;;
    kokoro)
        manage_kokoro "$2"
        ;;
    whisper)
        manage_whisper "$2"
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac
