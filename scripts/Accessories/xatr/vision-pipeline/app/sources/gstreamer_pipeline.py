from __future__ import annotations

import cv2
import time

from app.sources.base import FrameSource


class GstreamerPipelineSource(FrameSource):
    def __init__(self, pipeline: str) -> None:
        self.pipeline = pipeline
        self.cap = None


    def open(self) -> None:
        self.cap = cv2.VideoCapture(self.pipeline, cv2.CAP_GSTREAMER)
        if not self.cap.isOpened():
            raise RuntimeError(f"Could not open Gstreamer pipeline: {self.pipeline}")

    def read(self):
        if self.cap is None:
            raise RuntimeError("Gstreamer pipeline not opened")
        return self.cap.read()

    def grab(self):
        return self.cap.grab()

    def close(self) -> None:
        if self.cap is not None:
            self.cap.release()
            self.cap = None