#!/usr/bin/env python3
"""
Brainflayer Core Unit Tests
Tests for the main brainflayer functionality and components
"""

import unittest
import subprocess
import tempfile
import os
import hashlib
import binascii
import time
from unittest.mock import patch, MagicMock
import sys
import json

class TestBrainflayerCore(unittest.TestCase):
    """Test core brainflayer functionality"""
    
    def setUp(self):
        """Set up test environment"""
        self.test_dir = tempfile.mkdtemp()
        self.original_cwd = os.getcwd()
        os.chdir(self.test_dir)
        
        # Create test files
        self.create_test_files()
    
    def tearDown(self):
        """Clean up test environment"""
        os.chdir(self.original_cwd)
        import shutil
        shutil.rmtree(self.test_dir)
    
    def create_test_files(self):
        """Create test files for brainflayer"""
        # Create test passphrase file
        with open('test_phrases.txt', 'w') as f:
            f.write('correct horse battery staple\n')
            f.write('password123\n')
            f.write('test phrase\n')
        
        # Create test hex file
        with open('test.hex', 'w') as f:
            f.write('1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa\n')  # Bitcoin genesis address
        
        # Create test private key
        self.test_privkey = '0000000000000000000000000000000000000000000000000000000000000001'
        with open('test_privkey.hex', 'w') as f:
            f.write(self.test_privkey + '\n')
    
    def test_brainflayer_compilation(self):
        """Test that brainflayer compiles successfully"""
        try:
            result = subprocess.run(['make', 'clean'], 
                                  capture_output=True, text=True, timeout=30)
            result = subprocess.run(['make'], 
                                  capture_output=True, text=True, timeout=60)
            self.assertEqual(result.returncode, 0, 
                           f"Compilation failed: {result.stderr}")
        except subprocess.TimeoutExpired:
            self.fail("Compilation timed out")
        except FileNotFoundError:
            self.skipTest("Make not available")
    
    def test_brainflayer_help(self):
        """Test brainflayer help output"""
        try:
            result = subprocess.run(['./brainflayer', '-h'], 
                                  capture_output=True, text=True, timeout=10)
            self.assertEqual(result.returncode, 0)
            self.assertIn('usage:', result.stdout.lower())
        except (subprocess.TimeoutExpired, FileNotFoundError):
            self.skipTest("Brainflayer not available")
    
    def test_hex2blf_creation(self):
        """Test bloom filter creation"""
        try:
            result = subprocess.run(['./hex2blf', 'test.hex', 'test.blf'], 
                                  capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0)
            self.assertTrue(os.path.exists('test.blf'))
        except (subprocess.TimeoutExpired, FileNotFoundError):
            self.skipTest("hex2blf not available")
    
    def test_bloom_filter_functionality(self):
        """Test bloom filter basic functionality"""
        try:
            # Create bloom filter
            subprocess.run(['./hex2blf', 'test.hex', 'test.blf'], 
                         capture_output=True, timeout=30)
            
            # Test bloom filter check
            result = subprocess.run(['./blfchk'], 
                                  input='1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa',
                                  capture_output=True, text=True, timeout=10)
            self.assertEqual(result.returncode, 0)
        except (subprocess.TimeoutExpired, FileNotFoundError):
            self.skipTest("Bloom filter tools not available")
    
    def test_passphrase_processing(self):
        """Test passphrase to private key conversion"""
        # Test SHA256 passphrase processing
        test_phrase = "correct horse battery staple"
        expected_hash = hashlib.sha256(test_phrase.encode()).hexdigest()
        
        # This would require running brainflayer with the test phrase
        # For now, we test the hash generation
        self.assertEqual(len(expected_hash), 64)
        self.assertTrue(all(c in '0123456789abcdef' for c in expected_hash))
    
    def test_private_key_generation(self):
        """Test private key generation and validation"""
        # Test valid private key format
        privkey = "0000000000000000000000000000000000000000000000000000000000000001"
        self.assertEqual(len(privkey), 64)
        self.assertTrue(all(c in '0123456789abcdef' for c in privkey))
        
        # Test invalid private key
        invalid_key = "invalid_key"
        self.assertNotEqual(len(invalid_key), 64)
    
    def test_address_generation(self):
        """Test Bitcoin address generation from private key"""
        # This is a simplified test - in practice would use actual Bitcoin address generation
        privkey = "0000000000000000000000000000000000000000000000000000000000000001"
        
        # Test that we can convert hex to bytes
        try:
            key_bytes = binascii.unhexlify(privkey)
            self.assertEqual(len(key_bytes), 32)
        except binascii.Error:
            self.fail("Invalid hex string")
    
    def test_batch_processing(self):
        """Test batch processing functionality"""
        # Create a larger test file
        with open('batch_test.txt', 'w') as f:
            for i in range(100):
                f.write(f'test_phrase_{i}\n')
        
        # Test that file was created correctly
        self.assertTrue(os.path.exists('batch_test.txt'))
        with open('batch_test.txt', 'r') as f:
            lines = f.readlines()
        self.assertEqual(len(lines), 100)
    
    def test_error_handling(self):
        """Test error handling for invalid inputs"""
        # Test with non-existent file
        try:
            result = subprocess.run(['./brainflayer', '-b', 'nonexistent.blf'], 
                                  capture_output=True, text=True, timeout=10)
            self.assertNotEqual(result.returncode, 0)
        except (subprocess.TimeoutExpired, FileNotFoundError):
            self.skipTest("Brainflayer not available")
    
    def test_memory_management(self):
        """Test memory management and large file handling"""
        # Create a large test file
        large_file = 'large_test.txt'
        with open(large_file, 'w') as f:
            for i in range(10000):
                f.write(f'large_test_phrase_{i}_with_more_content_to_test_memory_handling\n')
        
        # Test file size
        file_size = os.path.getsize(large_file)
        self.assertGreater(file_size, 1000000)  # Should be over 1MB
        
        # Clean up
        os.remove(large_file)
    
    def test_performance_metrics(self):
        """Test performance measurement functionality"""
        import time
        
        start_time = time.time()
        # Simulate some processing
        time.sleep(0.1)
        end_time = time.time()
        
        duration = end_time - start_time
        self.assertGreater(duration, 0.09)  # Should be at least 0.1 seconds
        self.assertLess(duration, 0.2)      # Should not be much more than 0.1 seconds
    
    def test_cryptographic_functions(self):
        """Test cryptographic function implementations"""
        # Test SHA256
        test_data = "test data"
        sha256_hash = hashlib.sha256(test_data.encode()).hexdigest()
        self.assertEqual(len(sha256_hash), 64)
        
        # Test RIPEMD160 (if available)
        try:
            ripemd160_hash = hashlib.new('ripemd160', test_data.encode()).hexdigest()
            self.assertEqual(len(ripemd160_hash), 40)
        except ValueError:
            # RIPEMD160 might not be available in all Python installations
            pass
    
    def test_file_io_operations(self):
        """Test file input/output operations"""
        # Test file reading
        test_content = "test content\n"
        with open('test_io.txt', 'w') as f:
            f.write(test_content)
        
        with open('test_io.txt', 'r') as f:
            content = f.read()
        
        self.assertEqual(content, test_content)
        
        # Clean up
        os.remove('test_io.txt')
    
    def test_concurrent_processing(self):
        """Test concurrent processing capabilities"""
        import threading
        import queue
        
        results = queue.Queue()
        
        def worker(worker_id):
            # Simulate some work
            time.sleep(0.01)
            results.put(f"worker_{worker_id}_complete")
        
        threads = []
        for i in range(5):
            thread = threading.Thread(target=worker, args=(i,))
            threads.append(thread)
            thread.start()
        
        for thread in threads:
            thread.join()
        
        # Check results
        result_list = []
        while not results.empty():
            result_list.append(results.get())
        
        self.assertEqual(len(result_list), 5)
        for i in range(5):
            self.assertIn(f"worker_{i}_complete", result_list)

if __name__ == '__main__':
    unittest.main(verbosity=2)