Pod::Spec.new do |s|
  s.name = 'connection_banner'
  s.version = '0.1.0'
  s.summary = 'Connection banner for Flutter.'
  s.homepage = 'https://github.com/muktadirsonyy911/connection_banner'
  s.license = { :type => 'MIT', :file => '../LICENSE' }
  s.author = 'Muktadir Sony'
  s.source = { :path => '.' }
  s.source_files = 'connection_banner/Sources/connection_banner/**/*.swift'
  s.vendored_frameworks = 'connection_banner/Frameworks/ConnectionCore.xcframework'
  s.frameworks = 'Network', 'UIKit'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.9'
end
