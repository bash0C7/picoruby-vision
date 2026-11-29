MRuby::Gem::Specification.new('picoruby-vision-example') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Single-binary example for picoruby-vision (app.rb embedded)'

  spec.add_dependency 'mruby-compiler2'
  spec.add_dependency 'picoruby-mruby'
  spec.add_dependency 'picoruby-env'
  spec.add_dependency 'picoruby-vision'

  binname = 'picoruby-vision-example'
  build.bins << binname

  src     = "#{dir}/tools/main/main.c"
  bin_obj = objfile(src.pathmap("#{build_dir}/tools/main/%n"))
  file bin_obj => ["#{MRUBY_ROOT}/include/picoruby.h", src] do
    cc.run bin_obj, src
  end

  file exefile("#{build.build_dir}/bin/#{binname}") => [bin_obj, build.libmruby_static] do |f|
    build.linker.run f.name, f.prerequisites
  end
end
