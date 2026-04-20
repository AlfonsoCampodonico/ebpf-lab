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

	"github.com/cilium/ebpf"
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

	objs := bpfObjects{}
	if err := loadBpfObjects(&objs, nil); err != nil {
		log.Fatalf("load: %v", err)
	}
	defer objs.Close()

	tp, err := link.Tracepoint("syscalls", "sys_enter_execve", objs.HandleExecve, nil)
	if err != nil {
		log.Fatalf("attach: %v", err)
	}
	defer tp.Close()

	rd, err := ringbuf.NewReader(objs.Events)
	if err != nil {
		log.Fatalf("ringbuf: %v", err)
	}
	defer rd.Close()

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	go func() {
		<-ctx.Done()
		rd.Close()
	}()

	go func() {
		t := time.NewTicker(5 * time.Second)
		defer t.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-t.C:
				printTop5(objs.Counts)
			}
		}
	}()

	log.Println("execlog running. Ctrl-C to exit.")
	for {
		rec, err := rd.Read()
		if err != nil {
			if errors.Is(err, ringbuf.ErrClosed) {
				return
			}
			log.Printf("read: %v", err)
			continue
		}
		var e event
		if err := binary.Read(bytes.NewReader(rec.RawSample), binary.LittleEndian, &e); err != nil {
			continue
		}
		fmt.Printf("%-20d pid=%-6d uid=%-4d comm=%-15s path=%s\n",
			e.TsNs, e.Pid, e.Uid, cstr(e.Comm[:]), cstr(e.Filename[:]))
	}
}

func cstr(b []byte) string {
	if i := bytes.IndexByte(b, 0); i >= 0 {
		b = b[:i]
	}
	return string(b)
}

func printTop5(m *ebpf.Map) {
	type row struct {
		pid uint32
		n   uint64
	}
	var rows []row
	var key uint32
	var perCPU []uint64
	it := m.Iterate()
	for it.Next(&key, &perCPU) {
		var total uint64
		for _, v := range perCPU {
			total += v
		}
		rows = append(rows, row{key, total})
	}
	if err := it.Err(); err != nil {
		log.Printf("iter: %v", err)
		return
	}
	sort.Slice(rows, func(i, j int) bool { return rows[i].n > rows[j].n })
	if len(rows) > 5 {
		rows = rows[:5]
	}
	for _, r := range rows {
		fmt.Printf("[top5] pid=%d count=%d\n", r.pid, r.n)
	}
}
