#!/bin/bash
#
# Qdrant Memory Uninstallation Script
#
# This script removes the wrapper script and MCP configuration.
# Memory databases are preserved by default (can be removed with --purge).
#

set -e  # Exit on error

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║   Qdrant Memory - Uninstallation                             ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo

# Check for --purge flag
PURGE=false
if [ "$1" = "--purge" ]; then
    PURGE=true
    echo "⚠ PURGE MODE: Will delete all memory databases"
    echo
fi

# Paths
WRAPPER_PATH="$HOME/.local/bin/mcp-server-qdrant-session"
SYMLINK_PATH="$HOME/.local/bin/qdrant-memory"
PEEK_PATH="$HOME/.local/bin/claude-peek"
QDRANT_SERVER_PATH="$HOME/.local/bin/qdrant-server"
MEMORY_PATH="$HOME/.qdrant/sessions"

# Remove MCP configuration
echo "► Removing MCP configuration..."
if claude mcp get qdrant &>/dev/null; then
    # Try both user and local scopes
    claude mcp remove qdrant -s user 2>/dev/null && echo "  ✓ Removed from user config" || echo "  (not in user config)"
    claude mcp remove qdrant -s local 2>/dev/null && echo "  ✓ Removed from local config" || echo "  (not in local config)"
else
    echo "  ✓ No MCP configuration found"
fi

echo

# Remove wrapper script
echo "► Removing wrapper script..."
if [ -f "$WRAPPER_PATH" ]; then
    rm "$WRAPPER_PATH"
    echo "  ✓ Removed $WRAPPER_PATH"
else
    echo "  ✓ Wrapper not found (already removed)"
fi

# Remove symlink
if [ -L "$SYMLINK_PATH" ]; then
    rm "$SYMLINK_PATH"
    echo "  ✓ Removed symlink $SYMLINK_PATH"
fi

# Remove claude-peek
if [ -f "$PEEK_PATH" ]; then
    rm "$PEEK_PATH"
    echo "  ✓ Removed claude-peek"
fi

# Remove qdrant-server (if user wants)
if [ "$PURGE" = true ] && [ -f "$QDRANT_SERVER_PATH" ]; then
    rm "$QDRANT_SERVER_PATH"
    echo "  ✓ Removed qdrant-server binary"
fi

echo

# Handle memory databases
if [ "$PURGE" = true ]; then
    echo "► Removing memory databases..."
    if [ -d "$MEMORY_PATH" ]; then
        # Confirm deletion
        echo "  WARNING: This will delete ALL memory databases:"
        du -sh "$MEMORY_PATH"/* 2>/dev/null || echo "  (empty)"
        echo
        read -p "  Are you sure? Type 'yes' to confirm: " CONFIRM
        if [ "$CONFIRM" = "yes" ]; then
            rm -rf "$MEMORY_PATH"
            echo "  ✓ Removed all memory databases"
        else
            echo "  ✗ Cancelled - memory databases preserved"
        fi
    else
        echo "  ✓ No memory databases found"
    fi
else
    echo "► Preserving memory databases..."
    if [ -d "$MEMORY_PATH" ]; then
        echo "  Memory databases preserved at:"
        echo "  $MEMORY_PATH"
        echo
        echo "  To remove them later:"
        echo "  rm -rf $MEMORY_PATH"
        echo
        echo "  To remove now:"
        echo "  ./uninstall.sh --purge"
    else
        echo "  ✓ No memory databases found"
    fi
fi

echo
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║   Uninstallation Complete                                     ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo

# Summary
echo "Removed:"
echo "  ✓ MCP configuration"
echo "  ✓ Wrapper script"

if [ "$PURGE" = true ]; then
    echo "  ✓ Memory databases"
else
    echo "  ✗ Memory databases (preserved)"
fi

echo
echo "To reinstall:"
echo "  ./install.sh"
echo
