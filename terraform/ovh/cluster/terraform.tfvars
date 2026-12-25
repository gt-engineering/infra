# Not secret. Production values for the gtlab project.
project_id   = "49b14591fc004042bcf50a45ce0d84bd"
region       = "WAW1"
cluster_name = "gtlab-production"

# Pinned after the first apply (2026-12-25). Upgrade by changing this line.
kubernetes_version = "1.36"

node_flavor = "b3-8"
node_count  = 1
