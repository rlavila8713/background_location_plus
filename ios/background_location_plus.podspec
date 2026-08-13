Pod::Spec.new do |s|
  s.name             = 'background_location_plus'
  s.version          = '0.0.4'
  s.summary          = 'Reliable foreground and background location tracking for Flutter.'
  s.description      = <<-DESC
A Flutter plugin for reliable foreground and background location tracking on iOS and Android.
Uses CoreLocation on iOS and a Foreground Service with Fused Location on Android.
                       DESC
  s.homepage         = 'https://github.com/rlavila8713/background_location_plus'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'rlavila8713' => 'rlavila8713@github.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'background_location_plus/Sources/background_location_plus/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '12.0'

  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386'
  }
  s.swift_version = '5.0'

  s.resource_bundles = {
    'background_location_plus_privacy' => ['background_location_plus/Sources/background_location_plus/PrivacyInfo.xcprivacy']
  }
end
