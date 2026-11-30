# Thesis depends on an existing flooding checkout. Flooding owns experiments,
# analysis, and generated figure PDFs. This file only selects flooding targets
# and compiles the dissertation.

SHELL := /bin/sh

FLOODING_DIR ?= ../flooding
PROVIDER ?= libvirt
FLOODING_URL := https://github.com/TheBigRedOne/flooding.git
FLOODING_REV := 33dede41776305077b0fc49ef7e0b13d1e5ed94e

# Paths are relative to FLOODING_DIR. Add a line when a chapter includes that
# existing flooding PDF, for example:
# THESIS_FLOODING_FIGURES += results/solution_service_recovery_time.pdf
THESIS_FLOODING_FIGURES :=

FLOODING_FIGURE_PATHS := $(addprefix $(FLOODING_DIR)/,$(THESIS_FLOODING_FIGURES))

DISSERTATION_SOURCES := \
	dissertation.tex \
	header.tex \
	footer.tex \
	abstract.tex \
	acknowledgements.tex \
	glasgowthesis.cls \
	IEEEtran.bst \
	bibliography/dissertation.bib \
	10-introduction/introduction.tex \
	20-Background/background.tex \
	30-Problem\ Statement\ and\ Related\ Work/problem.tex \
	40-OptoFlood/optoflood.tex \
	50-Routing\ Accelaration/routing_acceleration.tex \
	60-Evaluation\ in\ Realistic\ Video\ Scenario/impact_on_user_experience.tex \
	70-Conclusion\ and\ Future\ Work/conclusion.tex \
	AA-appendix/appendix.tex \
	figures/NDN_Structure.pdf \
	figures/NDN_Packets_Processing_Flow.pdf \
	figures/NLSR_Workflow.pdf \
	figures/NDN_Producer_Mobility_Problem.pdf \
	figures/NDN_Producer_Mobility_Problem_Solution.pdf \
	figures/Interest_Flooding.pdf \
	40-OptoFlood/Topology.pdf \
	build/flooding-root.tex

.PHONY: all thesis flooding-checkout clean ch01 chAA

all: thesis

# Verify or bootstrap flooding, then build only the declared figure targets.
thesis: flooding-checkout build/flooding-root.tex
ifneq ($(strip $(THESIS_FLOODING_FIGURES)),)
	$(MAKE) -C $(FLOODING_DIR) PROVIDER=$(PROVIDER) $(THESIS_FLOODING_FIGURES)
endif
	$(MAKE) dissertation.pdf THESIS_FIGURES_CHECKED=1

dissertation.pdf: $(DISSERTATION_SOURCES) $(FLOODING_FIGURE_PATHS)
	@if [ -z "$(THESIS_FIGURES_CHECKED)" ]; then \
	  echo "Use 'make', 'make all', or 'make thesis'." >&2; \
	  exit 1; \
	fi
	latexmk -pdf -interaction=nonstopmode dissertation.tex

build/flooding-root.tex: makefile
	@mkdir -p build
	@set -eu; \
	path=$$(printf '%s' '$(FLOODING_DIR)' | tr '\\' '/'); \
	path=$${path%/}/results; \
	line="\\newcommand{\\floodingresults}{$$path}"; \
	if [ ! -f $@ ] || [ "$$(cat $@)" != "$$line" ]; then \
	  printf '%s\n' "$$line" > $@; \
	fi

# Read-only for an existing checkout. Clone only when the directory is absent.
flooding-checkout:
	@set -eu; \
	dir='$(FLOODING_DIR)'; \
	case "$$dir" in \
	  *' '*) echo "FLOODING_DIR must not contain spaces: $$dir" >&2; exit 1 ;; \
	esac; \
	if [ ! -e "$$dir" ]; then \
	  git clone '$(FLOODING_URL)' "$$dir"; \
	  git -C "$$dir" checkout --detach '$(FLOODING_REV)'; \
	elif [ ! -d "$$dir/.git" ]; then \
	  echo "FLOODING_DIR exists but is not a Git checkout: $$dir" >&2; \
	  exit 1; \
	fi; \
	head=$$(git -C "$$dir" rev-parse HEAD); \
	if [ "$$head" != '$(FLOODING_REV)' ]; then \
	  echo "flooding HEAD $$head does not match FLOODING_REV $(FLOODING_REV)" >&2; \
	  echo "The existing checkout was not modified." >&2; \
	  exit 1; \
	fi; \
	dirty=$$(git -C "$$dir" status --porcelain=v1 --untracked-files=no); \
	if [ -n "$$dirty" ]; then \
	  echo "flooding has uncommitted changes to tracked files:" >&2; \
	  printf '%s\n' "$$dirty" >&2; \
	  exit 1; \
	fi

ch01:
	latexmk -pdf ch-introduction.tex

chAA:
	latexmk -pdf ch-appendices.tex

# Thesis products only. This does not call flooding's clean targets.
clean:
	-latexmk -c dissertation.tex
	-latexmk -c ch-introduction.tex
	-latexmk -c ch-appendices.tex
	rm -f dissertation.pdf ch-introduction.pdf ch-appendices.pdf
	rm -rf build
