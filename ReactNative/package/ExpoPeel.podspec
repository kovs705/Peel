require 'json'
package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |s|
  s.name = 'ExpoPeel'
  s.version = package['version']
  s.summary = package['description']
  s.license = package['license']
  s.author = 'Peel contributors'
  s.homepage = 'https://www.npmjs.com/package/react-native-peel-button'
  s.source = { :http => "https://registry.npmjs.org/#{package['name']}/-/#{package['name']}-#{s.version}.tgz" }
  s.platform = :ios, '17.0'
  s.swift_version = '5.9'
  s.static_framework = true
  s.dependency 'ExpoModulesCore'
  s.frameworks = 'SwiftUI', 'MetalKit', 'Metal'
  s.source_files = 'ios/**/*.swift'
  s.resource_bundles = { 'ExpoPeelShaders' => ['ios/Peel/Film.metal'] }
  # The original 600 Hz solver needs optimized code in development builds too.
  s.pod_target_xcconfig = { 'SWIFT_OPTIMIZATION_LEVEL' => '-O', 'DEFINES_MODULE' => 'YES' }
end
