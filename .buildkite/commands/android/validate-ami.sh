#!/bin/bash -eu

EXPECTED_AMI="ami-0ba6d18d8c2a5012d"

fail() { echo "^^^ +++ FAIL: $*"; exit 1; }

echo "--- :aws: AMI"
token=$(curl -sfX PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 60')
ami=$(curl -sf -H "X-aws-ec2-metadata-token: $token" http://169.254.169.254/latest/meta-data/ami-id)
echo "$ami"
[[ "$ami" == "$EXPECTED_AMI" ]] || fail "expected $EXPECTED_AMI, got $ami"

echo "--- :buildkite: Agent"
buildkite-agent --version
buildkite-agent --version | grep -q 'version 4\.13\.0' || fail "expected buildkite-agent 4.13.0"

echo "--- :ruby: Rubies"
rbenv versions
for v in 3.3.14 3.4.13 4.0.10; do
  RBENV_VERSION=$v ruby -ropenssl -rpsych -rzlib -e 'puts "#{RUBY_VERSION} openssl=#{OpenSSL::OPENSSL_LIBRARY_VERSION}"' || fail "Ruby $v"
done
(cd android && [[ "$(ruby -e 'print RUBY_VERSION')" == "$(cat .ruby-version)" ]]) || fail "android/.ruby-version not honoured"

echo "--- :ruby: Ruby 3.4.9 is gone"
if out=$(RBENV_VERSION=3.4.9 ruby -v 2>&1); then fail "3.4.9 still runs: $out"; fi
echo "$out"
grep -q "version \`3.4.9' is not installed" <<<"$out" || fail "3.4.9 failed for an unexpected reason"

echo "--- :android: SDK"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[[ -n "$sdk" ]] || fail "ANDROID_HOME is not set"
ls "$sdk/platforms" "$sdk/ndk"
for p in android-37.0 android-37.1 android-37.2; do [[ -d "$sdk/platforms/$p" ]] || fail "missing $p"; done
for p in android-30 android-31 android-32; do [[ ! -e "$sdk/platforms/$p" ]] || fail "$p should be removed"; done
for n in 27.1.12297006 27.2.12479018 28.0.13004108; do [[ ! -e "$sdk/ndk/$n" ]] || fail "NDK $n should be removed"; done

echo "+++ :white_check_mark: The job ran on $EXPECTED_AMI with the expected tooling"
