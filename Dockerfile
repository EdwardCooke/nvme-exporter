FROM ubuntu:26.04
RUN apt-get update && apt-get install -y nvme-cli jq
COPY collect.sh /collect.sh
USER root
CMD ["/collect.sh"]