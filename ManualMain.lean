import SciLeanManual

open Verso.Genre.Manual

def main (args : List String) : IO UInt32 :=
  manualMain (%doc SciLeanManual) (options := args) (config := { emitTeX := false, emitHtmlSingle := .no })
