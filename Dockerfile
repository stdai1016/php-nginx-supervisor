ARG PHP_VERSION
ARG ALPINE_VER
FROM php:${PHP_VERSION}-fpm-alpine${ALPINE_VER}

ARG PUID=2000
ENV PUID ${PUID}
ARG PGID=2000
ENV PGID ${PGID}

WORKDIR /var/www/app

### php
RUN apk add --no-cache --update --virtual .build-deps shadow $PHPIZE_DEPS zlib-dev && \
    usermod -u ${PUID} www-data && \
    groupmod -g ${PGID} www-data && \
    docker-php-ext-install opcache && \
    apk del .build-deps

ADD php.ini /usr/local/etc/php/php.ini
ADD php.d/ /usr/local/etc/php/conf.d/
ADD php-fpm.conf /usr/local/etc/php-fpm.conf

#### php opcache
ARG OPCACHE_ENABLE=1
ENV OPCACHE_ENABLE ${OPCACHE_ENABLE}
ENV OPCACHE_MEMORY_CONSUMPTION 256
ENV OPCACHE_INTERNED_STRINGS_BUFFER 16
ENV OPCACHE_MAX_ACCELERATED_FILES 7963

### nginx
RUN apk add --no-cache nginx
ADD nginx.conf /etc/nginx/nginx.conf
ADD nginx.default.conf /etc/nginx/http.d/default.conf

### supervisor & crontab
RUN apk add --no-cache --update supervisor

ADD supervisord.conf /etc/supervisord.conf

ENV SUPERCRONIC_URL=https://github.com/aptible/supercronic/releases/download/v0.2.34/supercronic-linux-amd64 \
    SUPERCRONIC_SHA1SUM=e8631edc1775000d119b70fd40339a7238eece14 \
    SUPERCRONIC=supercronic-linux-amd64

RUN curl -fsSLO "$SUPERCRONIC_URL" \
 && echo "${SUPERCRONIC_SHA1SUM}  ${SUPERCRONIC}" | sha1sum -c - \
 && chmod +x "$SUPERCRONIC" \
 && mv "$SUPERCRONIC" "/usr/local/bin/${SUPERCRONIC}" \
 && ln -s "/usr/local/bin/${SUPERCRONIC}" /usr/local/bin/supercronic

### entrypoint 
ADD docker-entrypoint.sh /sbin/docker-entrypoint.sh
RUN chmod 755 /sbin/docker-entrypoint.sh

ENTRYPOINT ["/sbin/docker-entrypoint.sh"]

CMD ["supervisord", "--nodaemon", "--configuration", "/etc/supervisord.conf"]
