# Langfuse web app, for the Devtron build pipeline.
#
# Langfuse ships as a pre-built production image; this file only pins a specific,
# reproducible version so Devtron has something to build from a git repo and so
# upgrades are a one-line diff + PR here (instead of a floating `:3` tag that could
# change under you). Check release notes before bumping past a major version:
# https://github.com/langfuse/langfuse/releases
ARG LANGFUSE_VERSION=3.202.1
FROM docker.io/langfuse/langfuse:${LANGFUSE_VERSION}

# Next.js server listens on 3000 inside the container. Devtron's Service/Ingress
# config (not this file) controls what's actually exposed externally.
EXPOSE 3000
