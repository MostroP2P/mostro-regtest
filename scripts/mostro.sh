#!/usr/bin/env bash
#
# Mostro utilities.
# This should only be sourced, not executed directly

set -Eeuo pipefail

# Ensure script is sourced
[[ -n "$BASH_VERSION" ]] || fatal "This file must be sourced from bash."
[[ "$(caller 2>/dev/null | awk '{print $1}')" != "0" ]] || fatal "This file must be sourced, not executed."

# -----------------------------------------------------------------------------

# m/44'/1237'/38383'/0/0 -> identity
readonly MOSTRO_DERIVATION_PATH="m/44'/1237'/38383'/0"

readonly MOSTRO_TEST_FIAT_CODES=(VES PEN ARS USD)
readonly MOSTRO_TEST_PAYMENT_METHODS=(F2F BANK_TRANSFER)

mostro_cli() {
  mostro_cli_as "${MOSTRO_CLI_USER:-default}" "$@"
}

mostro_cli_as() {
  local user="$1"
  shift
  [[ "$user" =~ ^[A-Za-z0-9_-]+$ ]] \
    || fatal "invalid mostro-cli user '$user' (allowed: letters, digits, _ and -)"
  local mostro_pubkey relay
  mostro_pubkey=$(mostro_identity_public_key)
  relay="ws://nostr_relay:8080"
  docker_compose exec -T --user mostro -e "MCLI_DIR=/home/mostro/.mostro/mcli-${user}" mostro \
    mostro-cli -m "$mostro_pubkey" -r "$relay" "$@"
}

mostro_cli_ensure_identity() {
  local user="$1"
  if ! mostro_cli_as "$user" identity show >/dev/null 2>&1; then
    mostro_cli_as "$user" identity init
  fi
}

mostro_cli_identity_pubkey() {
  local key
  key=$(mostro_cli_as "$1" identity show 2>/dev/null | grep -oE '[0-9a-f]{64}' | head -1 || true)
  echo "${key:-not created yet (run ./devenv create_random_orders)}"
}

mostro_private_key_from_mnemonic_index() {
  local mnemonic="${@:1:$#-1}"
  local index="${!#}"
  private_key_from_mnemonic_path "$mnemonic" "$MOSTRO_DERIVATION_PATH/$index"
}

mostro_create_random_orders() {
  local user
  for user in alice bob; do
    mostro_cli_ensure_identity "$user"
    info "create random sell orders for $user"
    for _ in 0 1 2; do
      mostro_create_random_sell_order "$user"
    done
  done
}

mostro_create_random_sell_order() {
  local user="$1"

  local fiat_codes_len=${#MOSTRO_TEST_FIAT_CODES[@]}
  local fiat_code="${MOSTRO_TEST_FIAT_CODES[$((RANDOM % fiat_codes_len))]}"

  local payment_methods_len=${#MOSTRO_TEST_PAYMENT_METHODS[@]}
  local payment_method="${MOSTRO_TEST_PAYMENT_METHODS[$((RANDOM % payment_methods_len))]}"

  local fiat_amount=$((RANDOM % 46 + 5))
  local sats=$((RANDOM % 401 + 100))

  mostro_cli_as "$user" order new \
    --side sell \
    --currency "$fiat_code" \
    --fiat-amount "$fiat_amount" \
    --sats "$sats" \
    --payment-method "$payment_method" \
    --yes
}

mostro_identity_private_key() {
  if [[ -z "${MOSTRO_IDENTITY_PRIVATE_KEY-}" ]]; then
    local key
    key=$(mostro_private_key_from_mnemonic_index "$MOSTRO_MNEMONIC" 0)
    readonly MOSTRO_IDENTITY_PRIVATE_KEY="$key"
  fi
  echo "$MOSTRO_IDENTITY_PRIVATE_KEY"
}

mostro_identity_public_key() {
  local private_key=$(mostro_identity_private_key)
  if [[ -z "${MOSTRO_IDENTITY_PUBLIC_KEY-}" ]]; then
    local key
    key=$(public_key_from_private_key "$private_key")
    readonly MOSTRO_IDENTITY_PUBLIC_KEY="$key"
  fi
  echo "$MOSTRO_IDENTITY_PUBLIC_KEY"
}

alice_identity_private_key() {
  if [[ -z "${ALICE_IDENTITY_PRIVATE_KEY-}" ]]; then
    local key
    key=$(mostro_private_key_from_mnemonic_index "$ALICE_MNEMONIC" 0)
    readonly ALICE_IDENTITY_PRIVATE_KEY="$key"
  fi
  echo "$ALICE_IDENTITY_PRIVATE_KEY"
}

alice_identity_public_key() {
  local private_key=$(alice_identity_private_key)
  if [[ -z "${ALICE_IDENTITY_PUBLIC_KEY-}" ]]; then
    local key
    key=$(public_key_from_private_key "$private_key")
    readonly ALICE_IDENTITY_PUBLIC_KEY="$key"
  fi
  echo "$ALICE_IDENTITY_PUBLIC_KEY"
}

bob_identity_private_key() {
  if [[ -z "${BOB_IDENTITY_PRIVATE_KEY-}" ]]; then
    local key
    key=$(mostro_private_key_from_mnemonic_index "$BOB_MNEMONIC" 0)
    readonly BOB_IDENTITY_PRIVATE_KEY="$key"
  fi
  echo "$BOB_IDENTITY_PRIVATE_KEY"
}

bob_identity_public_key() {
  local private_key=$(bob_identity_private_key)
  if [[ -z "${BOB_IDENTITY_PUBLIC_KEY-}" ]]; then
    local key
    key=$(public_key_from_private_key "$private_key")
    readonly BOB_IDENTITY_PUBLIC_KEY="$key"
  fi
  echo "$BOB_IDENTITY_PUBLIC_KEY"
}