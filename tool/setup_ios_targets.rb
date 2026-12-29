# Adds the native files and the share extension to the Xcode project.
# Safe to run again: it skips what is already there.
# Usage: ruby tool/setup_ios_targets.rb
require 'xcodeproj'

project = Xcodeproj::Project.open('ios/Runner.xcodeproj')
runner = project.targets.find { |t| t.name == 'Runner' }
team = runner.build_configurations.first.build_settings['DEVELOPMENT_TEAM']
bundle = 'dev.harith.fajeralarm'

def group_for(project, path)
  project.main_group.find_subpath(path, true).tap { |g| g.set_source_tree('<group>'); g.set_path(path) }
end

def add_file(group, target, name)
  ref = group.files.find { |f| f.path == name } || group.new_reference(name)
  target.source_build_phase.add_file_reference(ref, true) if name.end_with?('.swift')
  ref
end

# app sources and settings
runner_group = project.main_group['Runner']
%w[FajerNative.swift AlarmKitScheduler.swift].each { |f| add_file(runner_group, runner, f) }
shared_group = group_for(project, 'Shared')
shared_ref = add_file(shared_group, runner, 'SharedStore.swift')

strings = runner_group.children.find { |c| c.display_name == 'InfoPlist.strings' }
unless strings
  strings = runner_group.new_variant_group('InfoPlist.strings')
  %w[ar en].each { |lang| strings.new_reference("#{lang}.lproj/InfoPlist.strings").name = lang }
  runner.resources_build_phase.add_file_reference(strings, true)
end
project.root_object.known_regions = (project.root_object.known_regions | %w[ar en])

# the adhan takbirs, which notifications can only play from the app bundle
stale = runner_group.files.find { |f| f.path == 'adhan_takbir.caf' }
if stale
  runner.resources_build_phase.remove_file_reference(stale)
  stale.remove_from_project
end
%w[adhan_haram_1.caf adhan_haram_2.caf].each do |name|
  ref = add_file(runner_group, runner, name)
  runner.resources_build_phase.add_file_reference(ref, true) unless runner.resources_build_phase.files_references.include?(ref)
end

runner.build_configurations.each do |config|
  s = config.build_settings
  s['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  # AlarmKit exists from iOS 26; older systems still run the app.
  s['OTHER_LDFLAGS'] = ['$(inherited)', '-weak_framework', 'AlarmKit', '-weak_framework', 'ActivityKit',
                        '-weak_framework', 'AppIntents']
end

def extension_target(project, runner, name, bundle_id, team, deployment)
  target = project.targets.find { |t| t.name == name }
  return target if target
  target = project.new_target(:app_extension, name, :ios, deployment)
  target.build_configurations.each do |config|
    s = config.build_settings
    s['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    s['PRODUCT_NAME'] = '$(TARGET_NAME)'
    s['INFOPLIST_FILE'] = "#{name}/Info.plist"
    s['CODE_SIGN_ENTITLEMENTS'] = "#{name}/#{name}.entitlements"
    s['DEVELOPMENT_TEAM'] = team
    s['SWIFT_VERSION'] = '5.0'
    s['TARGETED_DEVICE_FAMILY'] = '1,2'
    s['MARKETING_VERSION'] = '$(FLUTTER_BUILD_NAME)'
    s['CURRENT_PROJECT_VERSION'] = '$(FLUTTER_BUILD_NUMBER)'
    s['GENERATE_INFOPLIST_FILE'] = 'YES'
    s['SKIP_INSTALL'] = 'YES'
    s['CODE_SIGN_STYLE'] = 'Automatic'
  end
  # Flutter's version numbers come from Generated.xcconfig.
  base = project.files.find { |f| f.path&.end_with?('Flutter/Release.xcconfig') }
  target.build_configurations.each { |c| c.base_configuration_reference = base if base }

  runner.add_dependency(target)
  embed = runner.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' } ||
          runner.new_copy_files_build_phase('Embed Foundation Extensions').tap { |p| p.dst_subfolder_spec = '13' }
  embed.add_file_reference(target.product_reference, true).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  # Embedding must happen before Flutter's "Thin Binary" script, or Xcode
  # reports a dependency cycle.
  thin = runner.build_phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
  if thin
    runner.build_phases.delete(embed)
    runner.build_phases.insert(runner.build_phases.index(thin), embed)
  end
  target
end

share = extension_target(project, runner, 'ShareExtension', "#{bundle}.ShareExtension", team, '15.0')
share_group = group_for(project, 'ShareExtension')
add_file(share_group, share, 'ShareViewController.swift')
%w[Info.plist ShareExtension.entitlements].each { |f| share_group.files.find { |r| r.path == f } || share_group.new_reference(f) }
share.source_build_phase.add_file_reference(shared_ref, true)

project.save
puts 'iOS project updated'


# home screen widgets (WidgetKit needs iOS 17 for configurable widgets)
project = Xcodeproj::Project.open('ios/Runner.xcodeproj')
runner = project.targets.find { |t| t.name == 'Runner' }
team = runner.build_configurations.first.build_settings['DEVELOPMENT_TEAM']
widgets = extension_target(project, runner, 'FajerWidgets', 'dev.harith.fajeralarm.FajerWidgets', team, '17.0')
widgets.build_configurations.each do |c|
  c.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
  c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
end
widget_group = group_for(project, 'FajerWidgets')
add_file(widget_group, widgets, 'FajerWidgets.swift')
%w[Info.plist FajerWidgets.entitlements].each { |f| widget_group.files.find { |r| r.path == f } || widget_group.new_reference(f) }
shared = project.main_group['Shared'].files.find { |f| f.path == 'SharedStore.swift' }
widgets.source_build_phase.add_file_reference(shared, true) unless widgets.source_build_phase.files_references.include?(shared)
%w[SwiftUI WidgetKit].each { |name| widgets.add_system_framework(name) }
project.save
puts 'widgets added'
