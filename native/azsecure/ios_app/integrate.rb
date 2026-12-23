# Xcode projesine AzMonetizeIOS.mm, Google xcframework'leri, sistem çerçeveleri ve bağlayıcı ayarlarını ekler.
require 'xcodeproj'

proj_path, dest = ARGV
project = Xcodeproj::Project.open(proj_path)
target = project.targets.find { |t| t.respond_to?(:product_type) && t.product_type == 'com.apple.product-type.application' } || project.targets.first
puts "Hedef: #{target.name}"

group = project.main_group.find_subpath('azmonetize', false) || project.main_group.new_group('azmonetize', 'azmonetize')

src = group.new_reference('AzMonetizeIOS.mm')
bf = target.source_build_phase.add_file_reference(src, true)
bf.settings = { 'COMPILER_FLAGS' => '-fobjc-arc -fmodules -fcxx-modules -Wno-deprecated-declarations' }
shim = group.new_reference('AzSwiftShim.swift')
target.source_build_phase.add_file_reference(shim, true)

embed = target.copy_files_build_phases.find { |p| p.dst_subfolder_spec == '10' }
%w[GoogleMobileAds UserMessagingPlatform].each do |name|
  ref = group.new_reference("#{name}.xcframework")
  ref.last_known_file_type = 'wrapper.xcframework'
  target.frameworks_build_phase.add_file_reference(ref, true)
  bin = Dir.glob(File.join(dest, "#{name}.xcframework", 'ios-arm64*', "#{name}.framework", name)).reject { |p| p.include?('simulator') }.first
  kind = bin ? `file -b "#{bin}"` : ''
  puts "#{name}: #{kind.strip}"
  if kind.include?('dynamically linked')
    embed ||= target.new_copy_files_build_phase('Embed Frameworks').tap { |p| p.dst_subfolder_spec = '10' }
    e = embed.add_file_reference(ref, true)
    e.settings = { 'ATTRIBUTES' => %w[CodeSignOnCopy RemoveHeadersOnCopy] }
  end
end

target.add_system_frameworks(%w[AdSupport AppTrackingTransparency AudioToolbox AVFoundation CFNetwork CoreGraphics CoreMedia
  CoreTelephony CoreVideo Foundation JavaScriptCore MediaPlayer MessageUI MobileCoreServices Network QuartzCore
  SafariServices Security StoreKit SystemConfiguration UIKit UserNotifications WebKit])
if target.respond_to?(:add_system_library_tbd)
  target.add_system_library_tbd(%w[sqlite3 z])
else
  target.add_system_libraries(%w[sqlite3 z])
end

target.build_configurations.each do |c|
  s = c.build_settings
  flags = s['OTHER_LDFLAGS'] || ['$(inherited)']
  flags = flags.split(' ') if flags.is_a?(String)
  flags << '-ObjC' unless flags.include?('-ObjC')
  s['OTHER_LDFLAGS'] = flags
  fsp = s['FRAMEWORK_SEARCH_PATHS'] || ['$(inherited)']
  fsp = [fsp] if fsp.is_a?(String)
  fsp << '$(PROJECT_DIR)/azmonetize' unless fsp.include?('$(PROJECT_DIR)/azmonetize')
  s['FRAMEWORK_SEARCH_PATHS'] = fsp
  s['CLANG_ENABLE_MODULES'] = 'YES'
  s['SWIFT_VERSION'] ||= '5.0'
  s['ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES'] = 'YES'
  rp = s['LD_RUNPATH_SEARCH_PATHS'] || ['$(inherited)']
  rp = rp.split(' ') if rp.is_a?(String)
  rp << '@executable_path/Frameworks' unless rp.include?('@executable_path/Frameworks')
  s['LD_RUNPATH_SEARCH_PATHS'] = rp
  dt = s['IPHONEOS_DEPLOYMENT_TARGET']
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '14.0' if dt.nil? || dt.to_f < 14.0
end

project.save
puts 'Xcode projesi güncellendi.'
