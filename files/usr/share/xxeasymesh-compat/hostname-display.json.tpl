{
  "id": "xx_openwrt",
  "display_name": "__HOSTNAME__",
  "priority": 999,
  "match": {"al_mac_ouis": ["__OUI__"]},
  "wire": {
    "beacon_report_0x9a_len": 28,
    "cmdu_version": 0,
    "unicast_flags": "0x80",
    "multicast_relay_flags": "0xC0",
    "wsc_layout": "standard",
    "wsc_kdf": "hostap",
    "mirror_m1_rfbands": true,
    "enable_multiap_ext_subelem": true,
    "dual_m2_hidden_bh": false,
    "bh_m2_mode": "combined_0x60",
    "renew_required_tlvs": ["0x01","0x0F","0x10"],
    "per_band_timeout_sec": 20
  },
  "quirks": {
    "orphan_unlock_via_0x0008": true,
    "autoconfig_bare_response": true,
    "single_ssid_per_band": false,
    "supports_80211r_sync": true,
    "backhaul_force_wpa2": true,
    "steer_fallback": "assoc_control_0x8016"
  }
}
