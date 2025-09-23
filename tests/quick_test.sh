#!/bin/bash
# Quick Test for voice.sh - Basic functionality check

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🧪 Quick Voice.sh Test${NC}"
echo ""

# Test 1: Help command
echo -e "${BLUE}1. Testing help command...${NC}"
if ./voice.sh help >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Help command works${NC}"
else
    echo -e "${RED}❌ Help command failed${NC}"
fi

# Test 2: Stop (cleanup)
echo -e "${BLUE}2. Stopping any running services...${NC}"
./voice.sh stop >/dev/null 2>&1
sleep 2

# Test 3: Status (should show stopped)
echo -e "${BLUE}3. Testing status when stopped...${NC}"
./voice.sh status

# Test 4: Start services
echo -e "${BLUE}4. Starting services...${NC}"
./voice.sh start

# Test 5: Status (should show running)
echo -e "${BLUE}5. Testing status when running...${NC}"
./voice.sh status

# Test 6: Test health endpoints
echo -e "${BLUE}6. Testing health endpoints...${NC}"
if curl -s http://127.0.0.1:8880/health >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Kokoro health endpoint works${NC}"
else
    echo -e "${RED}❌ Kokoro health endpoint failed${NC}"
fi

if curl -s http://127.0.0.1:2022/health >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Whisper health endpoint works${NC}"
else
    echo -e "${RED}❌ Whisper health endpoint failed${NC}"
fi

# Test 7: Stop services
echo -e "${BLUE}7. Stopping services...${NC}"
./voice.sh stop

# Test 8: Final status check
echo -e "${BLUE}8. Final status check...${NC}"
./voice.sh status

echo ""
echo -e "${GREEN}🎉 Quick test completed!${NC}"


