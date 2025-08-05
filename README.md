# Openssl文件加密/解密工具

## 用法

- 可在secret.key修改相应的密码

- 单文件加密：
```
./bulk_cryptor.sh encrypt input.txt output.enc --key-file secret.key
```

- 单文件解密：
```
./bulk_cryptor.sh decrypt input.enc output.txt --key-file secret.key
```

- 批量加密：
```
./bulk_cryptor.sh encrypt ./input_dir/ ./output_dir/ --key-file secret.key
```

- 批量解密：
```
./bulk_cryptor.sh decrypt ./output_dir/ ./input_dir/ --key-file secret.key
```

## 效率测试
### 加密文件
- 文件大小
```
$ du -sh input_dir/*
9.8M    input_dir/10M-raw_data_2023-09-30.json
24K     input_dir/1.json
391M    input_dir/391M-raw_data_2023-07-17.json
63M     input_dir/63M-raw_data_2023-07-14.json
600K    input_dir/tg.json
```
- 加密

```
$ ./bulk_cryptor.sh encrypt ./input_dir/ ./output_dir/ --key-file secret.key
使用密钥文件: secret.key
2025-08-05 10:52:28 ENCRYPTED: ./input_dir/1.json -> ./output_dir/1.json.enc
2025-08-05 10:52:28 ENCRYPTED: ./input_dir/tg.json -> ./output_dir/tg.json.enc
2025-08-05 10:52:28 ENCRYPTED: ./input_dir/10M-raw_data_2023-09-30.json -> ./output_dir/10M-raw_data_2023-09-30.json.enc
2025-08-05 10:52:28 ENCRYPTED: ./input_dir/63M-raw_data_2023-07-14.json -> ./output_dir/63M-raw_data_2023-07-14.json.enc
2025-08-05 10:52:29 ENCRYPTED: ./input_dir/391M-raw_data_2023-07-17.json -> ./output_dir/391M-raw_data_2023-07-17.json.enc
批量操作完成! 共处理 5 个文件
查看详细日志: cryptor.log
===== 操作结束 (总耗时: .986241715s) =====
```

### 解密文件

- 文件大小

```
$ du -sh output_dir/*
9.8M    output_dir/10M-raw_data_2023-09-30.json.enc
24K     output_dir/1.json.enc
391M    output_dir/391M-raw_data_2023-07-17.json.enc
63M     output_dir/63M-raw_data_2023-07-14.json.enc
600K    output_dir/tg.json.enc
```

- 解密

```
使用密钥文件: secret.key
2025-08-05 10:55:40 DECRYPTED: ./output_dir/1.json.enc -> ./tmp_dir/1.json
2025-08-05 10:55:40 DECRYPTED: ./output_dir/tg.json.enc -> ./tmp_dir/tg.json
2025-08-05 10:55:41 DECRYPTED: ./output_dir/10M-raw_data_2023-09-30.json.enc -> ./tmp_dir/10M-raw_data_2023-09-30.json
2025-08-05 10:55:43 DECRYPTED: ./output_dir/63M-raw_data_2023-07-14.json.enc -> ./tmp_dir/63M-raw_data_2023-07-14.json
2025-08-05 10:55:58 DECRYPTED: ./output_dir/391M-raw_data_2023-07-17.json.enc -> ./tmp_dir/391M-raw_data_2023-07-17.json
批量操作完成! 共处理 5 个文件
查看详细日志: cryptor.log
===== 操作结束 (总耗时: 18.314567479s) =====
```


