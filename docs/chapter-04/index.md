# CI/CD for Multi-Component Python Projects

## Introduction

This chapter shows how CI/CD can support a multi-component Python project, using `irislab` as a working example. It follows a change from pull request through validation to release, covering ***GitHub Repository Configuration*** (including ***Version Handling***), ***Quality Gates***, ***Integration Tests***, ***Release***, and ***Security***. The workflows shown are tailored to IrisLab's particular architecture and delivery needs; another project may need different checks, triggers, dependencies, or release steps. Along the way, the chapter explains what each workflow can verify and how review policies, test reports, integration checks, security results, and shared version values shape the path from a proposed change to a releasable component.

## Overview

Use the navigation on the left to move through the chapter's sections:

| Section | Summary | Target Workflow |
| --- | --- | --- |
| [01 · GitHub Repository Configuration](section-01.md) | Trace a proposed change to its reviewer policy, lockfile, and local Poe task, then validate shared tool pins in [Version Handling](section-01.md#version-handling). | - |
| [02 · Quality Gates](section-02.md) | Run a component gate and interpret its test report. | `ci.yml` |
| [03 · Integration Tests](section-03.md) | Trace the API build to its Dockerfile and library inputs, then exercise the stack with Playwright and Artillery. | `integration.yml` |
| [04 · Release and Publish](section-04.md) | Preview a component version and identify what GitHub would publish. | `release.yml` |
| [05 · Security](section-05.md) | Scan the repository and interpret a Trivy result. | `security.yml` |

!!! info "Results in CI"
    The examples describe how the workflows are configured, not a guarantee that a hosted run is green. The [version loader](section-01.md#load-shared-tool-versions) must export the catalog values before later steps can use them.
