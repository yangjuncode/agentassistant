//go:build !linux && !windows

package main

func tryKDEWaylandTextInput(string) (bool, error) {
	return false, nil
}
