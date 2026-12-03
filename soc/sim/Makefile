TESTNAME ?= t0_8x8_blur_dma
TB_NAME  ?= test_bench
RADIX    ?= decimal

CONV_TESTS  = t0_8x8_blur t1_8x8_sharpen t2_8x8_edge_pat t3_16x16_sharpen t4_16x16_sobelx t5_16x16_negmax t6_12x10_extreme
DMA_TESTS   = $(addsuffix _dma,$(CONV_TESTS))
MAT_TESTS   = mm0_rand mm1_max mm2_ident
APP_TESTS   = $(CONV_TESTS) $(DMA_TESTS) $(MAT_TESTS) soc_irq_demo
INTEG_TESTS = isa_chk gpio_chk mmio_chk soc_chk
CSV_HEADER  = impl,test,nout,compute_cycles,e2e_cycles,mmio_rd,mmio_wr,poll_rd,hw_busy,total_cycles,selfcheck,vs_golden,vs_implA,dma_busy,mat_busy,irq,vs_mat_golden

all: build run

all_wave: build run wave

build:
	mkdir -p ../results/out
	cp -rf ../testcase/$(TESTNAME).v run_test.v
	vlib work
	vmap work work
	vlog -f compile.f | tee compile.log

run:
	vsim -l $(TESTNAME).log -voptargs=+acc -c $(TB_NAME) -do "log -r /*; run -all; quit -f"

wave:
	vsim -i -view vsim.wlf -do wave.do &

wave_all:
	vsim -i -view vsim.wlf -do "add wave vsim:/$(TB_NAME)/*; radix -$(RADIX)" &

list:
	@echo "Integration tests: $(INTEG_TESTS)"
	@echo "Application tests: $(APP_TESTS)"

integ:
	for t in $(INTEG_TESTS); do $(MAKE) build run TESTNAME=$$t || exit 1; done

regress:
	mkdir -p ../results/out
	echo "$(CSV_HEADER)" > ../results/results.csv
	for t in $(APP_TESTS); do $(MAKE) build run TESTNAME=$$t || exit 1; done

clean:
	rm -rf work vsim.dbg *.ini *.log *.wlf transcript run_test.v

help:
	@echo "make build|run|all TESTNAME=<test> ; make integ ; make regress ; make list"
