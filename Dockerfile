
FROM ubuntu:24.04

# Install application dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    bash \
    python3 \
    fortune-mod \
    fortunes-min \
    cowsay \
    ca-certificates && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Ubuntu installs fortune and cowsay under /usr/games
ENV PATH="/usr/games:${PATH}"

# Set application working directory
WORKDIR /app

# Copy application source
COPY wisecow.sh /app/wisecow.sh

# Give execution permission
RUN chmod +x /app/wisecow.sh

# Application port
EXPOSE 4499

# Start Wisecow
CMD ["bash", "/app/wisecow.sh"]
