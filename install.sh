#!/bin/bash
#
# Qdrant Memory Installation Script
#
# This script installs the per-directory persistent memory system for Claude Code.
# It sets up the wrapper script and configures Claude Code to use it globally.
#

set -e  # Exit on error

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║   Qdrant Memory - Installation                               ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo

# Check prerequisites
echo "► Checking prerequisites..."

# Check for Claude CLI
if ! command -v claude &> /dev/null; then
    echo "✗ Error: Claude Code CLI not found"
    echo "  Please install Claude Code first"
    exit 1
fi
echo "  ✓ Claude Code CLI found"

# Check for uvx
if ! command -v uvx &> /dev/null; then
    echo "✗ Error: uvx not found"
    echo "  Install with: curl -LsSf https://astral.sh/uv/install.sh | sh"
    exit 1
fi
echo "  ✓ uvx found"

# Check for lsof
if ! command -v lsof &> /dev/null; then
    echo "⚠ Warning: lsof not found"
    echo "  Automatic lock cleanup will not work"
    echo "  Install with: sudo apt install lsof (Ubuntu/Debian)"
    echo "  Continuing anyway..."
fi
echo "  ✓ lsof found (or skipped)"

echo

# Determine installation directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WRAPPER_SRC="$SCRIPT_DIR/bin/mcp-server-qdrant-session"
WRAPPER_DEST="$HOME/.local/bin/mcp-server-qdrant-session"

# Check if source wrapper exists
if [ ! -f "$WRAPPER_SRC" ]; then
    echo "✗ Error: Wrapper script not found at $WRAPPER_SRC"
    exit 1
fi

# Create ~/.local/bin if it doesn't exist
mkdir -p "$HOME/.local/bin"

# Install wrapper script
echo "► Installing wrapper script..."
cp "$WRAPPER_SRC" "$WRAPPER_DEST"
chmod +x "$WRAPPER_DEST"
echo "  ✓ Installed to $WRAPPER_DEST"

# Create symlink for convenience
ln -sf "$WRAPPER_DEST" "$HOME/.local/bin/qdrant-memory" 2>/dev/null || true
echo "  ✓ Created symlink: qdrant-memory"

# Install claude-peek visual explorer
PEEK_SRC="$SCRIPT_DIR/bin/claude-peek"
PEEK_DEST="$HOME/.local/bin/claude-peek"
if [ -f "$PEEK_SRC" ]; then
    cp "$PEEK_SRC" "$PEEK_DEST"
    chmod +x "$PEEK_DEST"
    echo "  ✓ Installed claude-peek (visual explorer)"
fi

# Check if ~/.local/bin is in PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo "  ⚠ Warning: $HOME/.local/bin is not in your PATH"
    echo "    Add this to your ~/.bashrc or ~/.zshrc:"
    echo "    export PATH=\"\$HOME/.local/bin:\$PATH\""
fi

echo

# Create storage directory
echo "► Creating storage directory..."
mkdir -p "$HOME/.qdrant/sessions"
echo "  ✓ Created $HOME/.qdrant/sessions"

echo

# Configure Claude Code MCP
echo "► Configuring Claude Code MCP..."

# Check if qdrant MCP already exists
if claude mcp get qdrant &>/dev/null; then
    echo "  ⚠ Qdrant MCP already configured"
    read -p "  Remove existing and reinstall? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "  Removing existing configuration..."
        claude mcp remove qdrant -s user 2>/dev/null || true
        claude mcp remove qdrant -s local 2>/dev/null || true
    else
        echo "  Keeping existing configuration"
        echo "  Installation complete (wrapper updated only)"
        exit 0
    fi
fi

# Add MCP server with user scope
echo "  Adding MCP server (user-global scope)..."
claude mcp add qdrant -s user -- mcp-server-qdrant-session

if [ $? -eq 0 ]; then
    echo "  ✓ MCP server configured"
else
    echo "  ✗ Failed to configure MCP server"
    exit 1
fi

echo

# Verify installation
echo "► Verifying installation..."

# Check wrapper exists and is executable
if [ -x "$WRAPPER_DEST" ]; then
    echo "  ✓ Wrapper script is executable"
else
    echo "  ✗ Wrapper script is not executable"
    exit 1
fi

# Check MCP configuration
if claude mcp get qdrant &>/dev/null; then
    echo "  ✓ MCP server is configured"
else
    echo "  ✗ MCP server is not configured"
    exit 1
fi

# Test MCP connection (with timeout)
echo "  Testing MCP connection..."
if timeout 15 claude mcp list 2>&1 | grep -q "qdrant.*Connected"; then
    echo "  ✓ MCP server is connected"
else
    echo "  ⚠ MCP connection test inconclusive"
    echo "    Try running: claude mcp list"
    echo "    If it shows '✗ Failed', see TROUBLESHOOTING.md"
fi

echo
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║   Installation Complete!                                      ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo
echo "Next steps:"
echo "  1. Start Claude Code in any directory"
echo "  2. Use qdrant-store and qdrant-find tools"
echo "  3. Memory persists per-directory across sessions"
echo
echo "Documentation:"
echo "  - README:          docs/README.md"
echo "  - Setup Guide:     docs/SETUP.md"
echo "  - Design Docs:     docs/DESIGN.md"
echo "  - Troubleshooting: docs/TROUBLESHOOTING.md"
echo
echo "Useful commands:"
echo "  claude mcp list                # Check MCP status"
echo "  claude mcp get qdrant          # View configuration"
echo "  ls ~/.qdrant/sessions/         # View memory databases"
echo
echo "To uninstall:"
echo "  ./uninstall.sh"
echo
