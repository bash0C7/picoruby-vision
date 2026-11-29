MRuby::Gem::Specification.new('picoruby-vision') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Apple Vision text recognition and face detection for PicoRuby on macOS and iOS'

  next if build.is_a?(MRuby::CrossBuild)

  ext_dir = "#{dir}/ext/PicoRubyVision"
  package = "PicoRubyVision"
  swift_build = ["swift", "build", "-c", "release", "--package-path", ext_dir]

  ok = system(*swift_build)
  raise "swift build failed for #{package}" unless ok

  lib_dir = IO.popen([*swift_build, "--show-bin-path"], &:read).strip
  raise "swift build --show-bin-path failed for #{package}" unless $?.success?
  build.linker.flags     << "-L#{lib_dir}"
  build.linker.libraries << package
  build.linker.flags     << "-L/usr/lib/swift"
  build.linker.flags     << "-Wl,-rpath,/usr/lib/swift"
end
