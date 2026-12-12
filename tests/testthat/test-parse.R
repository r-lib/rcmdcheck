test_that("can parse basic package information from file", {
  skip_on_cran()
  outfile <- "bikedata-ok.log"
  check <- parse_check(test_path(outfile))

  expect_equal(check$package, "bikedata")
  expect_equal(check$version, "0.0.3")
  expect_equal(check$rversion, "3.4.1")
})

cli::test_that_cli("install log is captured", {
  skip_on_cran()
  outfile <- "RSQLServer-install"
  path <- test_path(outfile)
  check <- parse_check(path)

  expect_match(check$install_out, "unable to load shared object")

  expect_snapshot(
    print(check)
  )
})

test_that("install warnings are included in check warnings", {
  local_mocked_bindings(
    get_install_out = function(...) {
      paste(
        "** testing if installed package can be loaded",
        "Warning: something odd at load",
        "** testing if installed package keeps a record of temporary installation path",
        sep = "\n"
      )
    }
  )

  check <- parse_check(test_path("bikedata-ok.log"))

  expect_equal(
    check$warnings,
    paste(
      "checking for warnings during installation ... WARNING",
      "Warning: something odd at load",
      sep = "\n"
    )
  )
})

cli::test_that_cli("test failures are captured", {
  skip_on_cran()
  outfile <- "dataonderivatives-test"
  path <- test_path(outfile)
  check <- parse_check(path)

  expect_named(check$test_fail, "testthat")
  expect_match(check$test_fail[[1]], "BSDR API accesible")

  expect_snapshot(
    print(check)
  )
})

test_that("test failure, ERROR in new line", {
  skip_on_cran()
  outfile <- "fixtures/test-error.txt"
  check <- parse_check(test_path(outfile))
  expect_equal(length(check$errors), 1)
  expect_equal(length(check$warnings), 0)
  expect_equal(length(check$notes), 3)
})

test_that("result on the last line of a step", {
  skip_on_cran()
  # `R CMD check` output where a difference from tests/diff.Rout.save ends
  # the 'checking tests' step with " NOTE" and nothing after it
  outfile <- "fixtures/rout-save-note.txt"
  check <- parse_check(test_path(outfile))
  expect_equal(length(check$errors), 0)
  expect_equal(length(check$warnings), 0)
  expect_equal(length(check$notes), 1)
  expect_match(check$notes, "Comparing 'diff.Rout' to 'diff.Rout.save'")
})

test_that("result words in the output of a step are not results", {
  check <- parse_check(
    text = c(
      "* this is package 'foo' version '1.0.0'",
      "* checking a ... OK",
      "  see NOTE",
      "  and more",
      "* checking b ... [1s/2s] WARNING",
      "* checking c ...",
      "  output",
      " [3s/4s] ERROR",
      "* DONE",
      "Status: 1 ERROR, 1 WARNING"
    )
  )
  expect_equal(check$errors, "checking c ...\n  output\n [3s/4s] ERROR")
  expect_equal(check$warnings, "checking b ... [1s/2s] WARNING")
  expect_equal(check$notes, character())
})

# data frame coercion -----------------------------------------------------

test_that("can coerce to data frame", {
  skip_on_cran()
  outfile <- "REDCapR-fail.log"
  check <- parse_check(test_path(outfile))
  df <- as.data.frame(check, which = "new")

  expect_equal(nrow(df), 1)
  expect_equal(df$type, "error")
})

test_that("successful check yields zero rows", {
  skip_on_cran()
  outfile <- "bikedata-ok.log"
  check <- parse_check(test_path(outfile))
  df <- as.data.frame(check, which = "new")

  expect_equal(nrow(df), 0)
})

test_that("hash_check drops time stamps", {
  n1 <- "checking R code for possible problems ... [7s/9s] NOTE\nblah"
  n2 <- "checking R code for possible problems ... [17s] NOTE\nfoo"
  n3 <- "checking R code for possible problems ... NOTE\nand more"
  expect_equal(hash_check(n1), hash_check(n2))
  expect_equal(hash_check(n1), hash_check(n3))
})

test_that("results are not recycled to zero", {
  ok <- parse_check(test_path("REDCapR-ok.log"))
  fail <- parse_check(test_path("REDCapR-fail.log"))

  # Happens e.g. with `rcmdcheck::cran_check_results()`
  ok$rversion <- character()
  fail$rversion <- character()

  # Used to be "+" because of the recycling to zero
  out <- compare_checks(ok, fail)
  expect_equal(out$status, "-")
})
