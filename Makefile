.SUFFIXES : .c .o .obj .exe .dll .def

SHELL := /bin/sh

CC       := gcc
CXX      := g++
LD       := g++
CFLAGS   := -Wall -DOS2EMX_PLAIN_CHAR
CXXFLAGS := -Wall -DOS2EMX_PLAIN_CHAR
LDFLAGS  :=
LDLIBS   :=

TCPIPV4LIBDIR = /lang/gcc/usr/lib/tcpipv4

TEST_DIRS    := io process misc startup str network
TEST_SRCS    := $(foreach dir,$(TEST_DIRS),$(wildcard $(dir)/*.c))
TEST_DEPS    := $(TEST_SRCS:.c=.d)
TEST_OBJS    := $(TEST_SRCS:.c=.o)
TEST_EXES-no := %-dll.c
TEST_EXES    := $(patsubst %.c,%.exe,$(filter-out $(TEST_EXES-no),$(TEST_SRCS)))
TEST-no      := %-sh.exe
TESTS        := $(addsuffix .test,$(filter-out $(TEST-no),$(TEST_EXES)))

define test_template
$(1) : $(1:.test=)
	@echo Testing $$<
	@d=$$(dir $$<); \
	n=$$(notdir $$<); \
	cd $$$$d; \
	if cmd.exe /c $$$$n > $$$$n.log 2>&1; then \
	  echo "PASSED"; \
	  rm -f $$$$n.log; \
	else \
	  echo "FAILED: see the $$$$d$$$$n.log"; \
	fi
endef

%.d : %.c
	$(CC) $(CFLAGS) -MM -MP -MT "$(@:.d=.o) $@" -MF $@ $<

%.d : %.cpp
	$(CXX) $(CXXFLAGS) -MM -MP -MT "$(@:.d=.o) $@" -MF $@ $<

%.o : %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.o : %.cpp
	$(CXX) $(CXXFLAGS) -c -o $@ $<

%.exe : %.o
	$(LD) $(LDFLAGS) -o $@ $^ $(LDLIBS)

.PHONY : all $(TESTS) clean

all : $(TEST_EXES) $(TESTS)
	@echo -----; \
	failed_log=; \
	passed=0; \
	failed=0; \
	for l in $(TESTS:.test=.log); do \
	  if test -f $$l; then \
	    failed_log="$$failed_log $$l"; \
	    failed=$$(($$failed + 1)); \
	  else \
	    passed=$$(($$passed + 1)); \
	  fi; \
	done; \
	echo "PASSED: $$passed"; \
	echo "FAILED: $$failed"; \
	test $$failed = 0 || echo "FAILED test log: $$failed_log"

$(foreach t, $(TESTS), $(eval $(call test_template, $(t))))

startup/cwdefault-1.exe : startup/cwdefault-1.def
startup/cwdefault-1.exe : LDFLAGS += -Zomf

startup/heapvote.dll : LDFLAGS =
startup/heapvote.dll : startup/heapvote-1-dll.o
	$(LD) -Zomf -Zdll $(LDFLAGS) -o $@ $^ $(LDLIBS)

startup/heapvote-1.exe : startup/heapvote.dll
startup/heapvote-1.exe : LDFLAGS += -Zhigh-mem

network/ioctl-1.exe: LDFLAGS += -L$(TCPIPV4LIBDIR)

# Keep the DLL names within 8.3. The DLLs are loaded by dlopen(), so do not link
# the test programs against them.
network/dllterm%.dll : network/dllterm-%-dll.o
	$(LD) -Zomf -Zdll $(LDFLAGS) -o $@ $^ $(LDLIBS)

network/dllterm-1.exe : | network/dllterm1.dll
network/dllterm-2.exe : | network/dllterm2.dll
network/dllterm-3.exe : | network/dllterm3.dll

misc/wl-1.exe: misc/wl-1.def misc/wl-1-dll.dll
misc/wl-1.exe: LDFLAGS += -Zomf
misc/wl-1.exe: EMXOMFLD_TYPE := WLINK
misc/wl-1.exe: EMXOMFLD_LINKER := wl.exe

misc/wl-1-dll.dll: misc/wl-1-dll.o
	$(LD) -Zomf -Zdll $(LDFLAGS) -o $@ $^ $(LDLIBS)

DLLEXPORT-1-DLL_O := misc/dllexport-1-dll.o
DLLEXP-1_DLL := misc/dllexp-1.dll
DLLEXPORT-1-DLL_DEF := misc/dllexport-1-dll.def
DLLEXPORT-1_O := misc/dllexport-1.o
DLLEXPORT-1_EXE := misc/dllexport-1.exe

misc/dllexport-1.exe: misc/dllexport-1.o misc/dllexport-1-dll
	rm -f $(DLLEXPORT-1_EXE); \
	export GCCOPT=; # export multiply defined by __declspec(dllexport) + .def without -s \
	$(LD) -Zdll $(LDFLAGS) -o $(DLLEXP-1_DLL) $(DLLEXPORT-1-DLL_O) $(DLLEXPORT-1-DLL_DEF) $(LDLIBS)
	-$(LD) $(LDFLAGS) -o $(DLLEXPORT-1_EXE) $(DLLEXPORT-1_O) $(DLLEXP-1_DLL) $(LDLIBS)
	rm -f $(DLLEXPORT-1_EXE); \
	export GCCOPT=; # export multiply defined by __declspec(dllexport) + .def with -s \
	$(LD) -Zdll -s $(LDFLAGS) -o $(DLLEXP-1_DLL) $(DLLEXPORT-1-DLL_O)  $(DLLEXPORT-1-DLL_DEF) $(LDLIBS)
	-$(LD) $(LDFLAGS) -o $(DLLEXPORT-1_EXE) $(DLLEXPORT-1_O) $(DLLEXP-1_DLL) $(LDLIBS)
	rm -f $(DLLEXPORT-1_EXE); \
	export GCCOPT=; # __declspec(dllexport) without -s \
	$(LD) -Zdll $(LDFLAGS) -o $(DLLEXP-1_DLL) $(DLLEXPORT-1-DLL_O) $(LDLIBS)
	-$(LD) $(LDFLAGS) -o $(DLLEXPORT-1_EXE) $(DLLEXPORT-1_O) $(DLLEXP-1_DLL) $(LDLIBS)
	rm -f $(DLLEXPORT-1_EXE); \
	export GCCOPT=; # __declspec(dllexport) with -s \
	$(LD) -Zdll -s $(LDFLAGS) -o $(DLLEXP-1_DLL) $(DLLEXPORT-1-DLL_O) $(LDLIBS)
	-$(LD) $(LDFLAGS) -o $(DLLEXPORT-1_EXE) $(DLLEXPORT-1_O) $(DLLEXP-1_DLL) $(LDLIBS)

.PHONY: misc/dllexport-1-dll

misc/dllexport-1-dll: misc/dllexport-1-dll.o

clean :
	rm -f $(TEST_SRCS:.c=.bak)
	rm -f $(TEST_DEPS)
	rm -f $(TEST_OBJS)
	rm -f $(TEST_EXES)
	rm -f $(addsuffix .log,$(TEST_EXES))
	rm -f startup/heapvote.dll
	rm -f misc/wl-1-dll.dll
	rm -f misc/dllexp-1.dll
	rm -f network/dllterm*.dll

ifeq ($(filter %clean, $(MAKECMDGOALS)),)
-include $(TEST_DEPS)
endif
