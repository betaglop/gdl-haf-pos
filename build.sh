#!/bin/bash
# Code drift uniquement — le build Docker est auto-suffisant.
set -e

echo "🔧 Génération du code drift (build_runner)..."
dart run build_runner build --delete-conflicting-outputs

echo "✅ Drift généré."
