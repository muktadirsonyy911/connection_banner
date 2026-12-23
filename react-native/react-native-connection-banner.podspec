require 'json'

package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |s|
  s.name = 'react-native-connection-banner'
  s.version = package['version']
  s.summary = package['description']
  s.homepage = 'https://github.com/muktadirsonyy911/connection_banner'
  s.license = package['license']
  s.author = 'Muktadir Sony'
  s.source = { :git => "#{s.homepage}.git", :tag => s.version.to_s }
  s.platforms = { :ios => min_ios_version_supported }
  s.source_files = 'ios/*.{h,mm}'
  s.vendored_frameworks = 'ios/Frameworks/ConnectionCore.xcframework'
  s.frameworks = 'Network', 'UIKit'
  install_modules_dependencies(s)
end
