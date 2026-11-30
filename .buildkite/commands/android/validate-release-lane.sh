#!/bin/bash -eu

# Mirrors build-and-upload-release.sh up to the upload, then validates the Play key instead of uploading.

aws s3 cp "s3://a8c-apps-ci-secrets/${BUILDKITE_PIPELINE_SLUG}/wordpress-tv-upload.jks" android/app/wordpress-tv-upload.jks --quiet
aws s3 cp "s3://a8c-apps-ci-secrets/${BUILDKITE_PIPELINE_SLUG}/play-service-account.json" android/play-service-account.json --quiet

git fetch --tags --force || echo "warning: could not fetch tags; versionName will fall back to 0.0.1"

echo "--- :robot_face: Building signed release AAB + APK"
cd android
./gradlew --no-daemon --stacktrace -PversionCode="$BUILDKITE_BUILD_NUMBER" :app:bundleRelease :app:assembleRelease

echo "--- :arrow_up: Uploading to Buildkite artifacts"
buildkite-agent artifact upload "app/build/outputs/bundle/release/*.aab"
buildkite-agent artifact upload "app/build/outputs/apk/release/*.apk"

echo "--- :rubygems: Setting up Gems"
ruby -v
install_gems

echo "--- :google_play: Validating the Play service account (no upload)"
bundle exec fastlane run validate_play_store_json_key json_key:play-service-account.json
