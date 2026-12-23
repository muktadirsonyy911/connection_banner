Pod::Spec.new do |s|
  s.name = 'ConnectionBanner'
  s.version = File.read(File.join(__dir__, 'gradle.properties'))[/^VERSION_NAME=(.+)$/, 1]
  s.summary = 'Offline, slow, server-down and Wi-Fi sign-in banner for iOS apps.'
  s.homepage = 'https://github.com/muktadirsonyy911/connection_banner'
  s.license = { :type => 'MIT', :file => 'LICENSE' }
  s.author = 'Muktadir Sony'
  s.source = { :git => "#{s.homepage}.git", :tag => s.version.to_s }
  s.platform = :ios, '15.0'
  s.swift_version = '5.9'
  s.source_files = 'ios/Sources/ConnectionBanner/**/*.swift'
  s.vendored_frameworks = 'ios/Frameworks/ConnectionCore.xcframework'
  s.frameworks = 'Network', 'UIKit', 'SwiftUI'
end
