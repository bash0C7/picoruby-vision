MRuby::Build.new do |conf|
  conf.toolchain :gcc

  conf.cc.defines << "MRB_TICK_UNIT=4"
  conf.cc.defines << "MRB_TIMESLICE_TICK_COUNT=3"
  conf.cc.defines << "PICORB_ALLOC_ALIGN=8"
  conf.cc.defines << "PICORB_ALLOC_ESTALLOC"
  conf.cc.defines << "PICORB_PLATFORM_POSIX"
  conf.cc.defines << "MRB_INT64"
  conf.cc.defines << "MRB_NO_BOXING"
  conf.cc.defines << "MRB_UTF8_STRING"

  conf.picoruby

  conf.gembox "mruby-posix"
  conf.gem core: "mruby-compiler2"
  conf.gem core: "mruby-bin-mrbc2"
  conf.gem core: "picoruby-mruby"
  conf.gembox "core"
  conf.gembox "stdlib"
  conf.gem core: "picoruby-env"

  conf.gem File.expand_path("..", __dir__)
  conf.gem "#{__dir__}/mrbgems/picoruby-vision-example"
end
