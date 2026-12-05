package com.smartspend.smart_spend_tracker

import io.flutter.embedding.android.FlutterFragmentActivity

// The SMS bridge is the local `smart_spend_sms` plugin (packages/smart_spend_sms),
// registered automatically in this engine and in background-sync engines.
// FragmentActivity is required by local_auth (fingerprint / screen-lock prompt).
class MainActivity : FlutterFragmentActivity()
