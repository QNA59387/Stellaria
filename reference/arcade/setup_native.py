"""Optional build: py -3.12 -m pip install cython && py -3.12 setup_native.py build_ext --inplace"""
from setuptools import Extension, setup
from Cython.Build import cythonize

setup(name="stellaria-native-accel", ext_modules=cythonize(
    [Extension("_native_accel", ["native_accel.pyx"])], language_level=3))
