FROM ubuntu:26.04
RUN apt-get update && \
    apt-get install -y nvme-cli jq && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY collect.sh /collect.sh

USER root
CMD ["/collect.sh"]
