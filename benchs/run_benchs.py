#!/usr/bin/env python3

import argparse
import csv
import subprocess
import pathlib
import os
from dataclasses import dataclass

@dataclass
class exec_environment:
    code_hash: str
    benchcode_hash: str
    hostname: str

@dataclass
class datapoint:
    name: str
    running_time: float
    env: exec_environment

def do_embedded_test(row):
    t = subprocess.run(row["Command line"], shell=True, capture_output=True)
    if(t.returncode != 0):
        print("Error running benchmark; skipping.")
        exit(1)
    ls = t.stdout.split(b'\t')
    return ls[1].decode()

def get_environment(parser):
    hostname = os.uname().nodename

    if(parser.originrev is None):
        return exec_environment(parser.currentrev,
                                parser.currentrev,
                                hostname)
    else:
        return exec_environment(parser.currentrev,
                                parser.originrev,
                                hostname)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        prog="run_benches.py",
        description="Collect benchmark results from a build tree")
    parser.add_argument('--currentrev', required=True)
    parser.add_argument('files', nargs='+')
    parser.add_argument('--originrev')

    args = parser.parse_args()
    print(args)

    exec_env = get_environment(args)
    basepath = os.getcwd()

    for path in args.files:
        p = pathlib.Path(path)
        fname = p.name
        dname = p.parent
        with open(p, newline='') as bfile:
            os.chdir(dname)
            torun = csv.DictReader(bfile, delimiter=',', escapechar='\\')
            for row in torun:
                print("Running", row["Name"])
                if(row["Type"] == "Embedded"):
                    res = do_embedded_test(row)
                else:
                    print("Unknown bench type")
                    exit(1)
                print(row["Name"], datapoint(row["Name"], res, exec_env))
            os.chdir(basepath)
