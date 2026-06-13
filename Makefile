.PHONY: bootstrap test privacy-guard cue-copy-guard static-audit swift-risk-scan preflight clean-derived-data

bootstrap:
	./scripts/bootstrap_macos.sh

test:
	./scripts/test_macos.sh

privacy-guard:
	./scripts/privacy_guard.sh

cue-copy-guard:
	./scripts/cue_copy_guard.sh

static-audit:
	./scripts/static_project_audit.sh

swift-risk-scan:
	./scripts/swift_static_risk_scan.sh

preflight: static-audit privacy-guard cue-copy-guard swift-risk-scan

clean-derived-data:
	rm -rf ~/Library/Developer/Xcode/DerivedData/PostureCoach-*
