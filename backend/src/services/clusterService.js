const db = require('../db');

// k=5 k-means model from Mohit (handover §4.3). Cluster assignments live in
// community_scores; the descriptive metadata lives in cluster_profiles.

async function fetchAreaCluster(sa2Code) {
  // Migration 029 dropped community_scores.cluster_label; the label
  // now lives only in cluster_profiles, joined via cluster_id.
  const result = await db.query(
    `SELECT cs.cluster_id, cp.cluster_label,
            cp.mean_ccs, cp.mean_was, cp.mean_transport_score,
            cp.mean_aged_care_per_1000, cp.mean_safety_score, cp.sa2_count
     FROM community_scores cs
     LEFT JOIN cluster_profiles cp ON cp.cluster_id = cs.cluster_id
     WHERE cs.sa2_code = $1`,
    [sa2Code]
  );
  return result.rows[0] || null;
}

// Plain-English description of a cluster for the area dashboard and the
// map popup. Sourced from the cluster_label + profile means.
function clusterDescription(row) {
  if (!row || row.cluster_id == null || row.cluster_id === 0) {
    return 'Cluster assignment is pending.';
  }
  const parts = [];
  if (row.mean_ccs != null) {
    parts.push(`average community score ${Math.round(row.mean_ccs)}`);
  }
  if (row.mean_was != null) {
    parts.push(`wellbeing access ${Math.round(row.mean_was)}`);
  }
  if (row.sa2_count != null) {
    parts.push(`${row.sa2_count} similar areas across Victoria`);
  }
  if (parts.length === 0) return row.cluster_label || '';
  return `${row.cluster_label} — ${parts.join(', ')}.`;
}

async function getAreaCluster(sa2Code) {
  const row = await fetchAreaCluster(sa2Code);
  if (!row) return null;
  return {
    id: row.cluster_id ?? null,
    label: row.cluster_label ?? null,
    description: clusterDescription(row),
  };
}

async function getClusterLayer() {
  // cluster_label joined from cluster_profiles (migration 029).
  const result = await db.query(
    `SELECT cs.sa2_code, cs.cluster_id, cp.cluster_label
     FROM community_scores cs
     LEFT JOIN cluster_profiles cp ON cp.cluster_id = cs.cluster_id
     WHERE cs.cluster_id IS NOT NULL AND cs.cluster_id > 0
     ORDER BY cs.sa2_code`
  );
  return result.rows;
}

async function listClusterProfiles() {
  const result = await db.query(
    `SELECT cluster_id, cluster_label, cluster_description,
            mean_ccs, mean_was, mean_transport_score,
            mean_aged_care_per_1000, mean_safety_score,
            mean_volunteering_rate, mean_rent_to_pension, sa2_count
     FROM cluster_profiles
     ORDER BY cluster_id`
  );
  return result.rows;
}

module.exports = { getAreaCluster, getClusterLayer, listClusterProfiles };
