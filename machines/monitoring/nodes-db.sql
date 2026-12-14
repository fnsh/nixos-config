CREATE TABLE IF NOT EXISTS node_keys (
    node_id text NOT NULL CHECK (node_id ~ '^[0-9a-f]{12}$'),
    fastd_pubkey text NOT NULL CHECK (fastd_pubkey ~ '^[0-9a-f]{64}$'),
    device text CHECK (device ~ '^[a-z0-9+.-]{1,128}$'),
    approved boolean NOT NULL DEFAULT false,
    first_seen timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (node_id, fastd_pubkey)
);

GRANT SELECT, INSERT (node_id, fastd_pubkey, device)
    ON node_keys TO "fastd-onboarding";
