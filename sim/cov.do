if {[info exists ::env(UVCOV_FILE)]} {
  set cov_file $::env(UVCOV_FILE)
} else {
  set cov_file "top.ucdb"
}
coverage save -onexit $cov_file
run -a
quit -f
