import std/os

switch("path", "$projectDir/../src")
# tests install into a scratch folder, never the real C:\TRNSYS18
switch("define", "trnRoot=" & getEnv("TEMP") / "trn-test-root")
