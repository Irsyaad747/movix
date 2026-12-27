# syntax=docker/dockerfile:1
# check=error=true
#
# Image untuk Vercel Container Runtime (dan Docker pada umumnya).
# Build:  docker build -f Dockerfile.vercel -t movix .
# Run:    docker run -p 80:80 -e RAILS_MASTER_KEY=... -e DATABASE_URL=... \
#                      -e MIDTRANS_SERVER_KEY=... movix
#
# Vercel: tambahkan Dockerfile.vercel di root project, lalu deploy.
# Server membaca PORT dari environment (default 80 di Vercel).

ARG RUBY_VERSION=4.0.5
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

WORKDIR /rails

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test"

# libpq5 dibutuhkan oleh gem pg; libyaml untuk psych; libjemalloc2 untuk memori.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y ca-certificates curl libpq5 libyaml-0-2 libjemalloc2 && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

ENV LD_PRELOAD="/usr/local/lib/libjemalloc.so"

FROM base AS build

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile

COPY . .

RUN bundle exec bootsnap precompile app/ lib/ && \
    chmod +x bin/* && \
    sed -i "s/\r$//g" bin/* && \
    sed -i 's/ruby\.exe$/ruby/' bin/* && \
    SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile

FROM base

RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash
USER 1000:1000

COPY --chown=rails:rails --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --chown=rails:rails --from=build /rails /rails

ENV PORT=80
EXPOSE 80

CMD ["./bin/vercel-entrypoint"]
