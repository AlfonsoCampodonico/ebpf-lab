// Lab 04 challenge — Go loader for execlog.
//
// Fill in the 4 TODOs. Running `make` in this directory invokes bpf2go
// to compile the .bpf.c file and generate execlog_bpfel.go; we then
// import the generated types here.

package main

import (
	"bytes"
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"log"
	"os"
	"os/signal"
	"sort"
	"syscall"
	"time"

	"github.com/cilium/ebpf/link"
	"github.com/cilium/ebpf/ringbuf"
	"github.com/cilium/ebpf/rlimit"
)

//go:generate go run github.com/cilium/ebpf/cmd/bpf2go -cc clang -target native -cflags "-O2 -g -Wall" bpf ./bpf/execlog.bpf.c -- -I./bpf

type event struct {
	TsNs     uint64
	Pid      uint32
	Uid      uint32
	Comm     [16]byte
	Filename [128]byte
}

func main() {
	if err := rlimit.RemoveMemlock(); err != nil {
		log.Fatalf("rlimit: %v", err)
	}

	// TODO 1: load the generated objects.
	// objs := bpfObjects{}
	// if err := loadBpfObjects(&objs, nil); err != nil {
	//     log.Fatalf("load: %v", err)
	// }
	// defer objs.Close()

	// TODO 2: attach the tracepoint.
	// tp, err := link.Tracepoint("syscalls", "sys_enter_execve", objs.HandleExecve, nil)
	// if err != nil { log.Fatalf("attach: %v", err) }
	// defer tp.Close()

	// TODO 3: open the ring buffer reader.
	// rd, err := ringbuf.NewReader(objs.Events)
	// if err != nil { log.Fatalf("ringbuf: %v", err) }
	// defer rd.Close()

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	// periodic top-5 printer
	go func() {
		t := time.NewTicker(5 * time.Second)
		defer t.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-t.C:
				// TODO 4: iterate objs.Counts with MapIterator, summing per-CPU values,
				// then print top-5 by count as "[top5] pid=X count=Y".
				_ = printTop5 // see helper below
			}
		}
	}()

	log.Println("execlog running. Ctrl-C to exit.")
	for {
		// if ctx done, close reader to unblock Read()
		select {
		case <-ctx.Done():
			return
		default:
		}

		// rec, err := rd.Read()
		// if err != nil {
		//     if errors.Is(err, ringbuf.ErrClosed) { return }
		//     log.Printf("read: %v", err); continue
		// }
		// var e event
		// if err := binary.Read(bytes.NewReader(rec.RawSample), binary.LittleEndian, &e); err != nil {
		//     continue
		// }
		// fmt.Printf("%-10d pid=%-6d uid=%-4d comm=%-15s path=%s\n",
		//     e.TsNs, e.Pid, e.Uid, cstr(e.Comm[:]), cstr(e.Filename[:]))
		_, _, _, _ = errors.New, binary.LittleEndian, bytes.NewReader, fmt.Printf
	}
}

func cstr(b []byte) string {
	if i := bytes.IndexByte(b, 0); i >= 0 {
		b = b[:i]
	}
	return string(b)
}

// Helper to iterate a per-CPU hash and aggregate.
func printTop5(m interface{ /* *ebpf.Map */ }) {
	// Filled in by TODO 4. Keep this function; the solution wires it up.
	_ = sort.SliceStable
}
